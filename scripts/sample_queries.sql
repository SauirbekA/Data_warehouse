-- ============================================================
-- University Data Warehouse - Sample Analytical Queries
-- ============================================================

-- 1. University KPIs per semester
SELECT * FROM vw_university_kpis ORDER BY semester_code;

-- 2. Top 10 students by GPA this semester
SELECT
    s.student_code,
    s.first_name || ' ' || s.last_name AS student_name,
    p.program_name,
    ap.gpa,
    ap.cumulative_gpa,
    ap.credits_taken,
    ap.credits_passed
FROM fact_academic_performance ap
JOIN dim_student s ON ap.student_id = s.student_id
JOIN dim_program p ON ap.program_id = p.program_id
JOIN dim_semester sem ON ap.semester_id = sem.semester_id
WHERE sem.is_current = TRUE
ORDER BY ap.gpa DESC
LIMIT 10;

-- 3. Department pass rates
SELECT * FROM vw_department_performance
ORDER BY semester_code DESC, pass_rate DESC;

-- 4. Revenue by program
SELECT * FROM vw_financial_summary
ORDER BY semester_code DESC, total_tuition DESC;

-- 5. Most productive researchers
SELECT
    professor_name,
    department_name,
    SUM(publications) AS total_publications,
    SUM(citations) AS total_citations,
    SUM(funding_amount) AS total_funding
FROM vw_research_productivity
GROUP BY professor_name, department_name
ORDER BY total_publications DESC
LIMIT 10;

-- 6. Student enrollment trends by faculty
SELECT
    d.faculty,
    sem.semester_code,
    COUNT(DISTINCT e.student_id) AS unique_students,
    COUNT(e.enrollment_id) AS total_enrollments,
    ROUND(AVG(e.final_grade), 2) AS avg_grade
FROM fact_enrollment e
JOIN dim_course c ON e.course_id = c.course_id
JOIN dim_department d ON c.department_id = d.department_id
JOIN dim_semester sem ON e.semester_id = sem.semester_id
GROUP BY d.faculty, sem.semester_code
ORDER BY d.faculty, sem.semester_code;

-- 7. Students at risk (low GPA + low attendance)
SELECT
    s.student_code,
    s.first_name || ' ' || s.last_name AS student_name,
    c.course_name,
    e.final_grade,
    e.attendance_pct,
    sem.semester_code
FROM fact_enrollment e
JOIN dim_student s ON e.student_id = s.student_id
JOIN dim_course c ON e.course_id = c.course_id
JOIN dim_semester sem ON e.semester_id = sem.semester_id
WHERE e.final_grade < 3.0
  AND e.attendance_pct < 80
  AND s.status = 'active'
ORDER BY e.final_grade ASC;

-- 8. Payment collection rate
SELECT
    sem.semester_code,
    COUNT(*) AS total_students,
    COUNT(*) FILTER (WHERE f.payment_status = 'paid') AS fully_paid,
    ROUND(
        COUNT(*) FILTER (WHERE f.payment_status = 'paid')::NUMERIC / COUNT(*) * 100, 2
    ) AS collection_rate_pct,
    ROUND(SUM(f.balance), 2) AS total_outstanding
FROM fact_financial f
JOIN dim_semester sem ON f.semester_id = sem.semester_id
GROUP BY sem.semester_code
ORDER BY sem.semester_code;
