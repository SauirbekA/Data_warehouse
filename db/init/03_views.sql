-- ============================================================
-- University Data Warehouse - Analytical Views
-- ============================================================

-- View: Student enrollment summary with course and professor details
CREATE OR REPLACE VIEW vw_enrollment_details AS
SELECT
    e.enrollment_id,
    s.student_code,
    s.first_name || ' ' || s.last_name AS student_name,
    s.status AS student_status,
    c.course_code,
    c.course_name,
    c.credits,
    d.department_name,
    d.faculty,
    p.first_name || ' ' || p.last_name AS professor_name,
    p.title AS professor_title,
    sem.semester_code,
    sem.semester_name,
    cl.building,
    cl.room_number,
    e.final_grade,
    e.attendance_pct,
    e.status AS enrollment_status
FROM fact_enrollment e
JOIN dim_student s ON e.student_id = s.student_id
JOIN dim_course c ON e.course_id = c.course_id
JOIN dim_department d ON c.department_id = d.department_id
JOIN dim_professor p ON e.professor_id = p.professor_id
JOIN dim_semester sem ON e.semester_id = sem.semester_id
LEFT JOIN dim_classroom cl ON e.classroom_id = cl.classroom_id;

-- View: Department performance dashboard
CREATE OR REPLACE VIEW vw_department_performance AS
SELECT
    d.department_name,
    d.faculty,
    sem.semester_code,
    COUNT(DISTINCT e.student_id) AS total_students,
    COUNT(e.enrollment_id) AS total_enrollments,
    ROUND(AVG(e.final_grade), 2) AS avg_grade,
    ROUND(AVG(e.attendance_pct), 2) AS avg_attendance,
    COUNT(*) FILTER (WHERE e.status = 'passed') AS passed_count,
    COUNT(*) FILTER (WHERE e.status = 'failed') AS failed_count,
    ROUND(
        COUNT(*) FILTER (WHERE e.status = 'passed')::NUMERIC /
        NULLIF(COUNT(*), 0) * 100, 2
    ) AS pass_rate
FROM fact_enrollment e
JOIN dim_course c ON e.course_id = c.course_id
JOIN dim_department d ON c.department_id = d.department_id
JOIN dim_semester sem ON e.semester_id = sem.semester_id
GROUP BY d.department_name, d.faculty, sem.semester_code;

-- View: Student academic progress
CREATE OR REPLACE VIEW vw_student_progress AS
SELECT
    s.student_code,
    s.first_name || ' ' || s.last_name AS student_name,
    pr.program_name,
    pr.degree_level,
    ap.semester_id,
    sem.semester_code,
    ap.gpa,
    ap.cumulative_gpa,
    ap.credits_taken,
    ap.credits_passed,
    ap.courses_taken,
    ap.courses_passed,
    pr.total_credits AS program_total_credits,
    ROUND(
        (SELECT SUM(credits_passed) FROM fact_academic_performance
         WHERE student_id = s.student_id)::NUMERIC /
        NULLIF(pr.total_credits, 0) * 100, 2
    ) AS completion_pct
FROM fact_academic_performance ap
JOIN dim_student s ON ap.student_id = s.student_id
JOIN dim_program pr ON ap.program_id = pr.program_id
JOIN dim_semester sem ON ap.semester_id = sem.semester_id;

-- View: Financial summary per semester
CREATE OR REPLACE VIEW vw_financial_summary AS
SELECT
    sem.semester_code,
    pr.program_name,
    COUNT(f.financial_id) AS total_records,
    ROUND(SUM(f.tuition_amount), 2) AS total_tuition,
    ROUND(SUM(f.scholarship), 2) AS total_scholarships,
    ROUND(SUM(f.discount), 2) AS total_discounts,
    ROUND(SUM(f.amount_paid), 2) AS total_collected,
    ROUND(SUM(f.balance), 2) AS total_outstanding,
    COUNT(*) FILTER (WHERE f.payment_status = 'paid') AS fully_paid,
    COUNT(*) FILTER (WHERE f.payment_status = 'pending') AS pending,
    COUNT(*) FILTER (WHERE f.payment_status = 'partial') AS partial
FROM fact_financial f
JOIN dim_program pr ON f.program_id = pr.program_id
JOIN dim_semester sem ON f.semester_id = sem.semester_id
GROUP BY sem.semester_code, pr.program_name;

-- View: Research productivity
CREATE OR REPLACE VIEW vw_research_productivity AS
SELECT
    p.professor_code,
    p.first_name || ' ' || p.last_name AS professor_name,
    p.title,
    d.department_name,
    d.faculty,
    sem.semester_code,
    r.publications,
    r.citations,
    r.projects_active,
    r.funding_amount,
    r.research_type
FROM fact_research r
JOIN dim_professor p ON r.professor_id = p.professor_id
JOIN dim_department d ON r.department_id = d.department_id
JOIN dim_semester sem ON r.semester_id = sem.semester_id;

-- View: University KPIs
CREATE OR REPLACE VIEW vw_university_kpis AS
SELECT
    sem.semester_code,
    (SELECT COUNT(*) FROM dim_student WHERE status = 'active') AS active_students,
    (SELECT COUNT(*) FROM dim_student WHERE status = 'graduated') AS graduated_students,
    (SELECT COUNT(*) FROM dim_professor WHERE status = 'active') AS active_professors,
    COUNT(DISTINCT e.student_id) AS enrolled_students,
    COUNT(e.enrollment_id) AS total_enrollments,
    ROUND(AVG(e.final_grade), 2) AS avg_grade,
    ROUND(AVG(e.attendance_pct), 2) AS avg_attendance,
    ROUND(
        COUNT(*) FILTER (WHERE e.status = 'passed')::NUMERIC /
        NULLIF(COUNT(*), 0) * 100, 2
    ) AS pass_rate
FROM fact_enrollment e
JOIN dim_semester sem ON e.semester_id = sem.semester_id
GROUP BY sem.semester_code;
