-- ============================================================
-- University Data Warehouse - Star Schema
-- PostgreSQL initialization script
-- ============================================================

-- ============================================================
-- DIMENSION TABLES
-- ============================================================

-- Dimension: Time
CREATE TABLE dim_time (
    time_id         SERIAL PRIMARY KEY,
    full_date       DATE NOT NULL UNIQUE,
    day_of_week     SMALLINT NOT NULL,
    day_name        VARCHAR(10) NOT NULL,
    day_of_month    SMALLINT NOT NULL,
    week_of_year    SMALLINT NOT NULL,
    month           SMALLINT NOT NULL,
    month_name      VARCHAR(10) NOT NULL,
    quarter         SMALLINT NOT NULL,
    semester        SMALLINT NOT NULL,  -- 1 or 2
    year            SMALLINT NOT NULL,
    academic_year   VARCHAR(9) NOT NULL, -- e.g. '2024-2025'
    is_weekend      BOOLEAN NOT NULL DEFAULT FALSE
);

-- Dimension: Student
CREATE TABLE dim_student (
    student_id      SERIAL PRIMARY KEY,
    student_code    VARCHAR(20) NOT NULL UNIQUE,
    first_name      VARCHAR(100) NOT NULL,
    last_name       VARCHAR(100) NOT NULL,
    gender          VARCHAR(10),
    date_of_birth   DATE,
    email           VARCHAR(150),
    phone           VARCHAR(20),
    address         TEXT,
    city            VARCHAR(100),
    state           VARCHAR(100),
    country         VARCHAR(100) DEFAULT 'Colombia',
    enrollment_date DATE NOT NULL,
    status          VARCHAR(20) NOT NULL DEFAULT 'active',  -- active, graduated, suspended, withdrawn
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Dimension: Professor
CREATE TABLE dim_professor (
    professor_id    SERIAL PRIMARY KEY,
    professor_code  VARCHAR(20) NOT NULL UNIQUE,
    first_name      VARCHAR(100) NOT NULL,
    last_name       VARCHAR(100) NOT NULL,
    gender          VARCHAR(10),
    email           VARCHAR(150),
    phone           VARCHAR(20),
    hire_date       DATE,
    title           VARCHAR(50),       -- PhD, MSc, etc.
    contract_type   VARCHAR(30),       -- full-time, part-time, adjunct
    status          VARCHAR(20) NOT NULL DEFAULT 'active',
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Dimension: Department
CREATE TABLE dim_department (
    department_id   SERIAL PRIMARY KEY,
    department_code VARCHAR(20) NOT NULL UNIQUE,
    department_name VARCHAR(150) NOT NULL,
    faculty         VARCHAR(150) NOT NULL,  -- Faculty/School the department belongs to
    head_professor  VARCHAR(100),
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Dimension: Program (Degree Programs / Careers)
CREATE TABLE dim_program (
    program_id      SERIAL PRIMARY KEY,
    program_code    VARCHAR(20) NOT NULL UNIQUE,
    program_name    VARCHAR(200) NOT NULL,
    degree_level    VARCHAR(50) NOT NULL,   -- undergraduate, masters, doctorate
    department_id   INT REFERENCES dim_department(department_id),
    total_credits   INT,
    duration_semesters SMALLINT,
    status          VARCHAR(20) DEFAULT 'active',
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Dimension: Course
CREATE TABLE dim_course (
    course_id       SERIAL PRIMARY KEY,
    course_code     VARCHAR(20) NOT NULL UNIQUE,
    course_name     VARCHAR(200) NOT NULL,
    credits         SMALLINT NOT NULL,
    department_id   INT REFERENCES dim_department(department_id),
    course_type     VARCHAR(30) DEFAULT 'mandatory', -- mandatory, elective
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Dimension: Classroom / Location
CREATE TABLE dim_classroom (
    classroom_id    SERIAL PRIMARY KEY,
    building        VARCHAR(100) NOT NULL,
    room_number     VARCHAR(20) NOT NULL,
    capacity        INT,
    room_type       VARCHAR(50),  -- lecture_hall, lab, seminar_room
    campus          VARCHAR(100) DEFAULT 'Main Campus',
    UNIQUE(building, room_number)
);

-- Dimension: Semester / Academic Period
CREATE TABLE dim_semester (
    semester_id     SERIAL PRIMARY KEY,
    semester_code   VARCHAR(10) NOT NULL UNIQUE,  -- e.g. '2024-1', '2024-2'
    semester_name   VARCHAR(50) NOT NULL,
    start_date      DATE NOT NULL,
    end_date        DATE NOT NULL,
    academic_year   VARCHAR(9) NOT NULL,
    is_current      BOOLEAN DEFAULT FALSE
);


-- ============================================================
-- FACT TABLES
-- ============================================================

-- Fact: Enrollment (student enrollments per course per semester)
CREATE TABLE fact_enrollment (
    enrollment_id   SERIAL PRIMARY KEY,
    student_id      INT NOT NULL REFERENCES dim_student(student_id),
    course_id       INT NOT NULL REFERENCES dim_course(course_id),
    professor_id    INT NOT NULL REFERENCES dim_professor(professor_id),
    semester_id     INT NOT NULL REFERENCES dim_semester(semester_id),
    classroom_id    INT REFERENCES dim_classroom(classroom_id),
    enrollment_date INT REFERENCES dim_time(time_id),
    -- Measures
    final_grade     NUMERIC(4,2),       -- 0.00 to 5.00
    attendance_pct  NUMERIC(5,2),       -- percentage
    status          VARCHAR(20) NOT NULL DEFAULT 'enrolled', -- enrolled, passed, failed, withdrawn
    credits         SMALLINT NOT NULL,
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Fact: Academic Performance (aggregated per student per semester)
CREATE TABLE fact_academic_performance (
    performance_id  SERIAL PRIMARY KEY,
    student_id      INT NOT NULL REFERENCES dim_student(student_id),
    program_id      INT NOT NULL REFERENCES dim_program(program_id),
    semester_id     INT NOT NULL REFERENCES dim_semester(semester_id),
    -- Measures
    gpa             NUMERIC(4,2),       -- Grade Point Average for the semester
    cumulative_gpa  NUMERIC(4,2),       -- Cumulative GPA
    credits_taken   SMALLINT,
    credits_passed  SMALLINT,
    credits_failed  SMALLINT,
    courses_taken   SMALLINT,
    courses_passed  SMALLINT,
    courses_failed  SMALLINT,
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(student_id, program_id, semester_id)
);

-- Fact: Financial (tuition and payments)
CREATE TABLE fact_financial (
    financial_id    SERIAL PRIMARY KEY,
    student_id      INT NOT NULL REFERENCES dim_student(student_id),
    program_id      INT NOT NULL REFERENCES dim_program(program_id),
    semester_id     INT NOT NULL REFERENCES dim_semester(semester_id),
    payment_date    INT REFERENCES dim_time(time_id),
    -- Measures
    tuition_amount  NUMERIC(12,2),
    scholarship     NUMERIC(12,2) DEFAULT 0,
    discount        NUMERIC(12,2) DEFAULT 0,
    amount_paid     NUMERIC(12,2),
    balance         NUMERIC(12,2),
    payment_method  VARCHAR(30),        -- cash, card, transfer, loan
    payment_status  VARCHAR(20) DEFAULT 'pending', -- pending, paid, overdue, partial
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Fact: Research (professor research output)
CREATE TABLE fact_research (
    research_id     SERIAL PRIMARY KEY,
    professor_id    INT NOT NULL REFERENCES dim_professor(professor_id),
    department_id   INT NOT NULL REFERENCES dim_department(department_id),
    semester_id     INT NOT NULL REFERENCES dim_semester(semester_id),
    publication_date INT REFERENCES dim_time(time_id),
    -- Measures
    publications    SMALLINT DEFAULT 0,
    citations       INT DEFAULT 0,
    projects_active SMALLINT DEFAULT 0,
    funding_amount  NUMERIC(12,2) DEFAULT 0,
    research_type   VARCHAR(50),       -- journal, conference, book_chapter, patent
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================
-- INDEXES for performance
-- ============================================================
CREATE INDEX idx_enrollment_student ON fact_enrollment(student_id);
CREATE INDEX idx_enrollment_course ON fact_enrollment(course_id);
CREATE INDEX idx_enrollment_semester ON fact_enrollment(semester_id);
CREATE INDEX idx_enrollment_professor ON fact_enrollment(professor_id);
CREATE INDEX idx_performance_student ON fact_academic_performance(student_id);
CREATE INDEX idx_performance_semester ON fact_academic_performance(semester_id);
CREATE INDEX idx_financial_student ON fact_financial(student_id);
CREATE INDEX idx_financial_semester ON fact_financial(semester_id);
CREATE INDEX idx_research_professor ON fact_research(professor_id);
CREATE INDEX idx_research_semester ON fact_research(semester_id);
CREATE INDEX idx_dim_time_year ON dim_time(year);
CREATE INDEX idx_dim_time_semester ON dim_time(semester);
CREATE INDEX idx_dim_student_status ON dim_student(status);
CREATE INDEX idx_dim_professor_status ON dim_professor(status);
