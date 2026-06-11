import os
import psycopg2
from psycopg2.extras import RealDictCursor
from fastapi import FastAPI, Query
from fastapi.staticfiles import StaticFiles
from fastapi.responses import HTMLResponse

app = FastAPI(title="University Data Warehouse", version="1.0.0")
app.mount("/static", StaticFiles(directory="static"), name="static")

DSN = (
    f"host={os.getenv('DW_HOST', 'localhost')} "
    f"port={os.getenv('DW_PORT', '5432')} "
    f"dbname={os.getenv('DW_NAME', 'university_dw')} "
    f"user={os.getenv('DW_USER', 'dw_admin')} "
    f"password={os.getenv('DW_PASSWORD', 'dw_secret_2024')}"
)


def query(sql: str, params: tuple = None) -> list[dict]:
    conn = psycopg2.connect(DSN)
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(sql, params)
            return [dict(r) for r in cur.fetchall()]
    finally:
        conn.close()


def query_one(sql: str, params: tuple = None) -> dict | None:
    rows = query(sql, params)
    return rows[0] if rows else None


# ── Pages ────────────────────────────────────────────────────

@app.get("/", response_class=HTMLResponse)
def index():
    with open("static/index.html") as f:
        return f.read()


# ── API: KPIs ────────────────────────────────────────────────

@app.get("/api/kpis")
def get_kpis():
    counts = query("""
        SELECT 'students' as label, COUNT(*) as value FROM dim_student WHERE status='active'
        UNION ALL SELECT 'graduated', COUNT(*) FROM dim_student WHERE status='graduated'
        UNION ALL SELECT 'professors', COUNT(*) FROM dim_professor WHERE status='active'
        UNION ALL SELECT 'programs', COUNT(*) FROM dim_program WHERE status='active'
        UNION ALL SELECT 'courses', COUNT(*) FROM dim_course
        UNION ALL SELECT 'departments', COUNT(*) FROM dim_department
        UNION ALL SELECT 'enrollments', COUNT(*) FROM fact_enrollment
    """)
    kpi = {r["label"]: r["value"] for r in counts}

    avg = query_one("""
        SELECT ROUND(AVG(final_grade)::numeric, 2) as avg_grade,
               ROUND(AVG(attendance_pct)::numeric, 2) as avg_attendance,
               ROUND(COUNT(*) FILTER (WHERE status='passed')::numeric / NULLIF(COUNT(*),0) * 100, 1) as pass_rate
        FROM fact_enrollment
    """)
    if avg:
        kpi.update(avg)

    fin = query_one("""
        SELECT ROUND(SUM(tuition_amount)::numeric, 0) as total_revenue,
               ROUND(SUM(amount_paid)::numeric, 0) as total_collected,
               ROUND(SUM(scholarship)::numeric, 0) as total_scholarships
        FROM fact_financial
    """)
    if fin:
        kpi.update(fin)
    return kpi


# ── API: Students ────────────────────────────────────────────

@app.get("/api/students")
def list_students(
    search: str = "",
    status: str = "",
    limit: int = Query(50, le=500),
    offset: int = 0,
):
    where, params = [], []
    if search:
        where.append("(s.first_name ILIKE %s OR s.last_name ILIKE %s OR s.student_code ILIKE %s)")
        params.extend([f"%{search}%"] * 3)
    if status:
        where.append("s.status = %s")
        params.append(status)

    clause = ("WHERE " + " AND ".join(where)) if where else ""
    params.extend([limit, offset])

    rows = query(f"""
        SELECT s.student_id, s.student_code, s.first_name, s.last_name,
               s.gender, s.email, s.city, s.status, s.enrollment_date::text,
               COALESCE(ap.gpa, 0) as gpa
        FROM dim_student s
        LEFT JOIN LATERAL (
            SELECT gpa FROM fact_academic_performance
            WHERE student_id = s.student_id ORDER BY semester_id DESC LIMIT 1
        ) ap ON true
        {clause}
        ORDER BY s.student_code
        LIMIT %s OFFSET %s
    """, tuple(params))

    total = query_one(f"SELECT COUNT(*) as total FROM dim_student s {clause}", tuple(params[:-2]) if params[:-2] else None)
    return {"data": rows, "total": total["total"] if total else 0}


@app.get("/api/students/{student_id}")
def get_student(student_id: int):
    student = query_one("SELECT * FROM dim_student WHERE student_id = %s", (student_id,))
    enrollments = query("""
        SELECT c.course_code, c.course_name, c.credits,
               p.first_name || ' ' || p.last_name as professor,
               sem.semester_code, e.final_grade, e.attendance_pct, e.status
        FROM fact_enrollment e
        JOIN dim_course c ON e.course_id = c.course_id
        JOIN dim_professor p ON e.professor_id = p.professor_id
        JOIN dim_semester sem ON e.semester_id = sem.semester_id
        WHERE e.student_id = %s
        ORDER BY sem.semester_code DESC, c.course_code
    """, (student_id,))
    performance = query("""
        SELECT sem.semester_code, ap.gpa, ap.cumulative_gpa,
               ap.credits_taken, ap.credits_passed, ap.courses_taken, ap.courses_passed
        FROM fact_academic_performance ap
        JOIN dim_semester sem ON ap.semester_id = sem.semester_id
        WHERE ap.student_id = %s ORDER BY sem.semester_code
    """, (student_id,))
    financial = query("""
        SELECT sem.semester_code, f.tuition_amount, f.scholarship, f.discount,
               f.amount_paid, f.balance, f.payment_method, f.payment_status
        FROM fact_financial f
        JOIN dim_semester sem ON f.semester_id = sem.semester_id
        WHERE f.student_id = %s ORDER BY sem.semester_code DESC
    """, (student_id,))
    return {"student": student, "enrollments": enrollments, "performance": performance, "financial": financial}


# ── API: Professors ──────────────────────────────────────────

@app.get("/api/professors")
def list_professors():
    return query("""
        SELECT p.professor_id, p.professor_code, p.first_name, p.last_name,
               p.title, p.email, p.contract_type, p.status, p.hire_date::text,
               COALESCE(r.pubs, 0) as total_publications,
               COALESCE(r.cites, 0) as total_citations
        FROM dim_professor p
        LEFT JOIN LATERAL (
            SELECT SUM(publications) as pubs, SUM(citations) as cites
            FROM fact_research WHERE professor_id = p.professor_id
        ) r ON true
        ORDER BY p.professor_code
    """)


# ── API: Courses ─────────────────────────────────────────────

@app.get("/api/courses")
def list_courses():
    return query("""
        SELECT c.course_id, c.course_code, c.course_name, c.credits, c.course_type,
               d.department_name, d.faculty,
               COUNT(e.enrollment_id) as total_enrollments,
               ROUND(AVG(e.final_grade)::numeric, 2) as avg_grade,
               ROUND(COUNT(*) FILTER (WHERE e.status='passed')::numeric / NULLIF(COUNT(*),0) * 100, 1) as pass_rate
        FROM dim_course c
        JOIN dim_department d ON c.department_id = d.department_id
        LEFT JOIN fact_enrollment e ON c.course_id = e.course_id
        GROUP BY c.course_id, c.course_code, c.course_name, c.credits, c.course_type,
                 d.department_name, d.faculty
        ORDER BY c.course_code
    """)


# ── API: Departments ─────────────────────────────────────────

@app.get("/api/departments")
def list_departments():
    return query("""
        SELECT d.department_id, d.department_code, d.department_name, d.faculty,
               d.head_professor,
               COUNT(DISTINCT c.course_id) as num_courses,
               COUNT(DISTINCT pr.program_id) as num_programs
        FROM dim_department d
        LEFT JOIN dim_course c ON d.department_id = c.department_id
        LEFT JOIN dim_program pr ON d.department_id = pr.department_id
        GROUP BY d.department_id, d.department_code, d.department_name, d.faculty, d.head_professor
        ORDER BY d.faculty, d.department_name
    """)


# ── API: Programs ────────────────────────────────────────────

@app.get("/api/programs")
def list_programs():
    return query("""
        SELECT p.program_id, p.program_code, p.program_name, p.degree_level,
               d.department_name, d.faculty,
               p.total_credits, p.duration_semesters, p.status
        FROM dim_program p
        JOIN dim_department d ON p.department_id = d.department_id
        ORDER BY d.faculty, p.program_name
    """)


# ── API: Enrollments ─────────────────────────────────────────

@app.get("/api/enrollments")
def list_enrollments(
    semester: str = "",
    department: str = "",
    status: str = "",
    limit: int = Query(100, le=500),
    offset: int = 0,
):
    where, params = [], []
    if semester:
        where.append("sem.semester_code = %s")
        params.append(semester)
    if department:
        where.append("d.department_code = %s")
        params.append(department)
    if status:
        where.append("e.status = %s")
        params.append(status)

    clause = ("WHERE " + " AND ".join(where)) if where else ""
    params.extend([limit, offset])

    rows = query(f"""
        SELECT e.enrollment_id,
               s.student_code, s.first_name || ' ' || s.last_name as student_name,
               c.course_code, c.course_name,
               d.department_name,
               p.first_name || ' ' || p.last_name as professor_name,
               sem.semester_code,
               e.final_grade, e.attendance_pct, e.status, e.credits
        FROM fact_enrollment e
        JOIN dim_student s ON e.student_id = s.student_id
        JOIN dim_course c ON e.course_id = c.course_id
        JOIN dim_department d ON c.department_id = d.department_id
        JOIN dim_professor p ON e.professor_id = p.professor_id
        JOIN dim_semester sem ON e.semester_id = sem.semester_id
        {clause}
        ORDER BY sem.semester_code DESC, s.student_code
        LIMIT %s OFFSET %s
    """, tuple(params))
    return rows


# ── API: Financial ───────────────────────────────────────────

@app.get("/api/financial")
def financial_summary():
    return query("SELECT * FROM vw_financial_summary ORDER BY semester_code DESC")


# ── API: Research ────────────────────────────────────────────

@app.get("/api/research")
def research_data():
    return query("SELECT * FROM vw_research_productivity ORDER BY semester_code DESC, publications DESC")


# ── API: Charts data ─────────────────────────────────────────

@app.get("/api/charts/student-status")
def chart_student_status():
    return query("SELECT status as label, COUNT(*) as value FROM dim_student GROUP BY status ORDER BY value DESC")


@app.get("/api/charts/gender")
def chart_gender():
    return query("SELECT gender as label, COUNT(*) as value FROM dim_student GROUP BY gender")


@app.get("/api/charts/grade-distribution")
def chart_grade_dist():
    return query("""
        SELECT CASE
            WHEN final_grade >= 4.5 THEN '4.5 - 5.0'
            WHEN final_grade >= 4.0 THEN '4.0 - 4.5'
            WHEN final_grade >= 3.5 THEN '3.5 - 4.0'
            WHEN final_grade >= 3.0 THEN '3.0 - 3.5'
            ELSE '< 3.0'
        END as label,
        COUNT(*) as value
        FROM fact_enrollment
        GROUP BY 1 ORDER BY 1
    """)


@app.get("/api/charts/enrollment-by-faculty")
def chart_enrollment_faculty():
    return query("""
        SELECT d.faculty as label, COUNT(DISTINCT e.student_id) as value
        FROM fact_enrollment e
        JOIN dim_course c ON e.course_id = c.course_id
        JOIN dim_department d ON c.department_id = d.department_id
        GROUP BY d.faculty ORDER BY value DESC
    """)


@app.get("/api/charts/department-performance")
def chart_dept_performance():
    return query("""
        SELECT d.department_name as label,
               ROUND(AVG(e.final_grade)::numeric, 2) as avg_grade,
               ROUND(COUNT(*) FILTER (WHERE e.status='passed')::numeric / NULLIF(COUNT(*),0) * 100, 1) as pass_rate
        FROM fact_enrollment e
        JOIN dim_course c ON e.course_id = c.course_id
        JOIN dim_department d ON c.department_id = d.department_id
        GROUP BY d.department_name ORDER BY avg_grade DESC
    """)


@app.get("/api/charts/payment-status")
def chart_payment():
    return query("""
        SELECT payment_status as label, COUNT(*) as value
        FROM fact_financial GROUP BY payment_status ORDER BY value DESC
    """)


@app.get("/api/charts/research-by-type")
def chart_research_type():
    return query("""
        SELECT research_type as label, SUM(publications) as value
        FROM fact_research GROUP BY research_type ORDER BY value DESC
    """)


# ── API: Semesters (for filters) ─────────────────────────────

@app.get("/api/semesters")
def list_semesters():
    return query("SELECT semester_code, semester_name, is_current FROM dim_semester ORDER BY semester_code DESC")


# ── API: SQL Explorer ────────────────────────────────────────

@app.post("/api/query")
def run_query(body: dict):
    sql = body.get("sql", "").strip()
    if not sql:
        return {"error": "Empty query"}

    lower = sql.lower()
    forbidden = ["drop", "delete", "truncate", "alter", "insert", "update", "create", "grant", "revoke"]
    for word in forbidden:
        if word in lower.split():
            return {"error": f"Write operations not allowed: {word}"}

    try:
        rows = query(sql)
        columns = list(rows[0].keys()) if rows else []
        return {"columns": columns, "rows": rows, "count": len(rows)}
    except Exception as e:
        return {"error": str(e)}
