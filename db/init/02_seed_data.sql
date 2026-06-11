-- ============================================================
-- University Data Warehouse - Seed Data
-- ============================================================

-- ============================================================
-- Populate dim_time (2020-01-01 to 2026-12-31)
-- ============================================================
INSERT INTO dim_time (full_date, day_of_week, day_name, day_of_month, week_of_year, month, month_name, quarter, semester, year, academic_year, is_weekend)
SELECT
    d::DATE AS full_date,
    EXTRACT(DOW FROM d)::SMALLINT AS day_of_week,
    TO_CHAR(d, 'Day') AS day_name,
    EXTRACT(DAY FROM d)::SMALLINT AS day_of_month,
    EXTRACT(WEEK FROM d)::SMALLINT AS week_of_year,
    EXTRACT(MONTH FROM d)::SMALLINT AS month,
    TO_CHAR(d, 'Month') AS month_name,
    EXTRACT(QUARTER FROM d)::SMALLINT AS quarter,
    CASE WHEN EXTRACT(MONTH FROM d) <= 6 THEN 1 ELSE 2 END AS semester,
    EXTRACT(YEAR FROM d)::SMALLINT AS year,
    CASE
        WHEN EXTRACT(MONTH FROM d) <= 6
        THEN (EXTRACT(YEAR FROM d)-1)::TEXT || '-' || EXTRACT(YEAR FROM d)::TEXT
        ELSE EXTRACT(YEAR FROM d)::TEXT || '-' || (EXTRACT(YEAR FROM d)+1)::TEXT
    END AS academic_year,
    CASE WHEN EXTRACT(DOW FROM d) IN (0,6) THEN TRUE ELSE FALSE END AS is_weekend
FROM generate_series('2020-01-01'::DATE, '2026-12-31'::DATE, '1 day'::INTERVAL) AS d;

-- ============================================================
-- Semesters
-- ============================================================
INSERT INTO dim_semester (semester_code, semester_name, start_date, end_date, academic_year, is_current) VALUES
('2023-1', '2023 - First Semester',  '2023-01-20', '2023-06-15', '2022-2023', FALSE),
('2023-2', '2023 - Second Semester', '2023-07-20', '2023-12-10', '2023-2024', FALSE),
('2024-1', '2024 - First Semester',  '2024-01-20', '2024-06-15', '2023-2024', FALSE),
('2024-2', '2024 - Second Semester', '2024-07-20', '2024-12-10', '2024-2025', FALSE),
('2025-1', '2025 - First Semester',  '2025-01-20', '2025-06-15', '2024-2025', FALSE),
('2025-2', '2025 - Second Semester', '2025-07-20', '2025-12-10', '2025-2026', FALSE),
('2026-1', '2026 - First Semester',  '2026-01-20', '2026-06-15', '2025-2026', TRUE),
('2026-2', '2026 - Second Semester', '2026-07-20', '2026-12-10', '2026-2027', FALSE);

-- ============================================================
-- Departments
-- ============================================================
INSERT INTO dim_department (department_code, department_name, faculty, head_professor) VALUES
('CS',   'Computer Science',           'Faculty of Engineering',           'Dr. Martinez'),
('EE',   'Electrical Engineering',      'Faculty of Engineering',           'Dr. Lopez'),
('ME',   'Mechanical Engineering',      'Faculty of Engineering',           'Dr. Gomez'),
('MATH', 'Mathematics',                 'Faculty of Sciences',              'Dr. Ruiz'),
('PHYS', 'Physics',                     'Faculty of Sciences',              'Dr. Torres'),
('BIO',  'Biology',                     'Faculty of Sciences',              'Dr. Herrera'),
('BA',   'Business Administration',     'Faculty of Business',              'Dr. Castro'),
('ECON', 'Economics',                   'Faculty of Business',              'Dr. Morales'),
('MED',  'Medicine',                    'Faculty of Health Sciences',       'Dr. Vargas'),
('PSY',  'Psychology',                  'Faculty of Social Sciences',       'Dr. Reyes'),
('LAW',  'Law',                         'Faculty of Law',                   'Dr. Diaz'),
('ARCH', 'Architecture',               'Faculty of Arts & Design',         'Dr. Mendoza');

-- ============================================================
-- Programs
-- ============================================================
INSERT INTO dim_program (program_code, program_name, degree_level, department_id, total_credits, duration_semesters) VALUES
('CS-UG',   'Computer Science',                 'undergraduate', 1, 160, 10),
('CS-MS',   'MSc Computer Science',             'masters',       1,  60,  4),
('EE-UG',   'Electrical Engineering',            'undergraduate', 2, 165, 10),
('ME-UG',   'Mechanical Engineering',            'undergraduate', 3, 170, 10),
('MATH-UG', 'Mathematics',                       'undergraduate', 4, 150,  8),
('BA-UG',   'Business Administration',           'undergraduate', 7, 145,  9),
('BA-MBA',  'MBA',                               'masters',       7,  60,  4),
('MED-UG',  'Medicine',                           'undergraduate', 9, 280, 14),
('PSY-UG',  'Psychology',                          'undergraduate', 10, 150, 10),
('LAW-UG',  'Law',                                 'undergraduate', 11, 160, 10),
('ARCH-UG', 'Architecture',                       'undergraduate', 12, 170, 10),
('ECON-UG', 'Economics',                           'undergraduate', 8, 150,  9);

-- ============================================================
-- Courses
-- ============================================================
INSERT INTO dim_course (course_code, course_name, credits, department_id, course_type) VALUES
-- Computer Science
('CS101', 'Introduction to Programming',      4, 1, 'mandatory'),
('CS201', 'Data Structures',                   4, 1, 'mandatory'),
('CS301', 'Database Systems',                  3, 1, 'mandatory'),
('CS302', 'Operating Systems',                 3, 1, 'mandatory'),
('CS401', 'Software Engineering',              3, 1, 'mandatory'),
('CS402', 'Artificial Intelligence',           3, 1, 'elective'),
('CS403', 'Computer Networks',                 3, 1, 'mandatory'),
('CS404', 'Machine Learning',                  3, 1, 'elective'),
-- Engineering
('EE101', 'Circuits I',                        4, 2, 'mandatory'),
('EE201', 'Electronics',                       4, 2, 'mandatory'),
('ME101', 'Statics',                           3, 3, 'mandatory'),
('ME201', 'Thermodynamics',                    3, 3, 'mandatory'),
-- Sciences
('MATH101', 'Calculus I',                      4, 4, 'mandatory'),
('MATH102', 'Calculus II',                     4, 4, 'mandatory'),
('MATH201', 'Linear Algebra',                  3, 4, 'mandatory'),
('MATH301', 'Statistics & Probability',        3, 4, 'mandatory'),
('PHYS101', 'Physics I',                       4, 5, 'mandatory'),
('PHYS102', 'Physics II',                      4, 5, 'mandatory'),
('BIO101',  'General Biology',                 4, 6, 'mandatory'),
-- Business
('BA101',  'Principles of Management',         3, 7, 'mandatory'),
('BA201',  'Marketing',                        3, 7, 'mandatory'),
('BA301',  'Financial Accounting',             3, 7, 'mandatory'),
('ECON101','Microeconomics',                   3, 8, 'mandatory'),
('ECON201','Macroeconomics',                   3, 8, 'mandatory'),
-- Health & Social
('MED101', 'Human Anatomy',                    5, 9, 'mandatory'),
('MED201', 'Physiology',                       5, 9, 'mandatory'),
('PSY101', 'Introduction to Psychology',       3, 10, 'mandatory'),
('PSY201', 'Cognitive Psychology',             3, 10, 'mandatory'),
-- Law & Architecture
('LAW101', 'Constitutional Law',               4, 11, 'mandatory'),
('LAW201', 'Civil Law',                        4, 11, 'mandatory'),
('ARCH101','Design Fundamentals',              4, 12, 'mandatory'),
('ARCH201','Architectural History',            3, 12, 'mandatory');

-- ============================================================
-- Classrooms
-- ============================================================
INSERT INTO dim_classroom (building, room_number, capacity, room_type, campus) VALUES
('Engineering Building',  '101', 60,  'lecture_hall',  'Main Campus'),
('Engineering Building',  '102', 40,  'lab',           'Main Campus'),
('Engineering Building',  '201', 80,  'lecture_hall',  'Main Campus'),
('Engineering Building',  '202', 30,  'lab',           'Main Campus'),
('Science Building',      '101', 100, 'lecture_hall',  'Main Campus'),
('Science Building',      '201', 40,  'lab',           'Main Campus'),
('Science Building',      '301', 60,  'lecture_hall',  'Main Campus'),
('Business Building',     '101', 80,  'lecture_hall',  'Main Campus'),
('Business Building',     '201', 50,  'seminar_room',  'Main Campus'),
('Medical Building',      '101', 120, 'lecture_hall',  'Health Campus'),
('Medical Building',      '201', 30,  'lab',           'Health Campus'),
('Social Sciences Bldg',  '101', 60,  'lecture_hall',  'Main Campus'),
('Social Sciences Bldg',  '201', 40,  'seminar_room',  'Main Campus'),
('Law Building',          '101', 80,  'lecture_hall',  'Main Campus'),
('Arts & Design Bldg',    '101', 50,  'lecture_hall',  'Main Campus'),
('Arts & Design Bldg',    '201', 30,  'lab',           'Main Campus');

-- ============================================================
-- Professors
-- ============================================================
INSERT INTO dim_professor (professor_code, first_name, last_name, gender, email, title, contract_type, hire_date) VALUES
('PROF001', 'Carlos',    'Martinez',  'M', 'c.martinez@university.edu',  'PhD', 'full-time',  '2010-02-01'),
('PROF002', 'Ana',       'Lopez',     'F', 'a.lopez@university.edu',     'PhD', 'full-time',  '2012-08-01'),
('PROF003', 'Luis',      'Gomez',     'M', 'l.gomez@university.edu',     'PhD', 'full-time',  '2011-01-15'),
('PROF004', 'Maria',     'Ruiz',      'F', 'm.ruiz@university.edu',      'PhD', 'full-time',  '2009-06-01'),
('PROF005', 'Jorge',     'Torres',    'M', 'j.torres@university.edu',    'PhD', 'full-time',  '2013-03-01'),
('PROF006', 'Laura',     'Herrera',   'F', 'l.herrera@university.edu',   'PhD', 'full-time',  '2015-01-10'),
('PROF007', 'Pedro',     'Castro',    'M', 'p.castro@university.edu',    'MBA', 'full-time',  '2014-08-01'),
('PROF008', 'Diana',     'Morales',   'F', 'd.morales@university.edu',   'PhD', 'full-time',  '2016-02-01'),
('PROF009', 'Andres',    'Vargas',    'M', 'a.vargas@university.edu',    'MD',  'full-time',  '2008-03-01'),
('PROF010', 'Sofia',     'Reyes',     'F', 's.reyes@university.edu',     'PhD', 'full-time',  '2017-07-01'),
('PROF011', 'Ricardo',   'Diaz',      'M', 'r.diaz@university.edu',      'PhD', 'full-time',  '2011-09-01'),
('PROF012', 'Camila',    'Mendoza',   'F', 'c.mendoza@university.edu',   'MSc', 'full-time',  '2018-01-15'),
('PROF013', 'Felipe',    'Ramirez',   'M', 'f.ramirez@university.edu',   'PhD', 'part-time',  '2019-02-01'),
('PROF014', 'Valentina', 'Gutierrez', 'F', 'v.gutierrez@university.edu', 'MSc', 'part-time',  '2020-07-01'),
('PROF015', 'Santiago',  'Rojas',     'M', 's.rojas@university.edu',     'PhD', 'adjunct',    '2021-01-10');

-- ============================================================
-- Students (50 sample students)
-- ============================================================
INSERT INTO dim_student (student_code, first_name, last_name, gender, date_of_birth, email, city, state, enrollment_date, status) VALUES
('STU001', 'Juan',       'Garcia',     'M', '2001-03-15', 'j.garcia@student.edu',     'Bogota',      'Cundinamarca', '2020-01-20', 'active'),
('STU002', 'Maria',      'Rodriguez',  'F', '2000-07-22', 'm.rodriguez@student.edu',  'Medellin',    'Antioquia',    '2020-01-20', 'active'),
('STU003', 'Andres',     'Hernandez',  'M', '2001-11-08', 'a.hernandez@student.edu',  'Cali',        'Valle',        '2020-01-20', 'active'),
('STU004', 'Laura',      'Martinez',   'F', '2002-01-30', 'l.martinez@student.edu',   'Barranquilla','Atlantico',    '2021-01-20', 'active'),
('STU005', 'Carlos',     'Lopez',      'M', '2001-05-12', 'c.lopez@student.edu',      'Bogota',      'Cundinamarca', '2020-07-20', 'active'),
('STU006', 'Sofia',      'Gonzalez',   'F', '2000-09-25', 's.gonzalez@student.edu',   'Medellin',    'Antioquia',    '2020-01-20', 'graduated'),
('STU007', 'Daniel',     'Perez',      'M', '2001-12-03', 'd.perez@student.edu',      'Bogota',      'Cundinamarca', '2021-01-20', 'active'),
('STU008', 'Valentina',  'Sanchez',    'F', '2002-04-18', 'v.sanchez@student.edu',    'Cali',        'Valle',        '2021-07-20', 'active'),
('STU009', 'Sebastian',  'Ramirez',    'M', '2000-08-10', 's.ramirez@student.edu',    'Cartagena',   'Bolivar',      '2019-01-20', 'graduated'),
('STU010', 'Isabella',   'Torres',     'F', '2001-06-28', 'i.torres@student.edu',     'Bucaramanga', 'Santander',    '2020-07-20', 'active'),
('STU011', 'Mateo',      'Flores',     'M', '2002-02-14', 'm.flores@student.edu',     'Bogota',      'Cundinamarca', '2022-01-20', 'active'),
('STU012', 'Gabriela',   'Rivera',     'F', '2001-10-05', 'g.rivera@student.edu',     'Medellin',    'Antioquia',    '2021-01-20', 'active'),
('STU013', 'Nicolas',    'Gomez',      'M', '2000-04-20', 'n.gomez@student.edu',      'Bogota',      'Cundinamarca', '2019-07-20', 'graduated'),
('STU014', 'Camila',     'Diaz',       'F', '2002-08-15', 'c.diaz@student.edu',       'Cali',        'Valle',        '2022-01-20', 'active'),
('STU015', 'Alejandro',  'Vargas',     'M', '2001-01-09', 'a.vargas@student.edu',     'Bogota',      'Cundinamarca', '2020-01-20', 'active'),
('STU016', 'Mariana',    'Castro',     'F', '2001-07-17', 'm.castro@student.edu',     'Barranquilla','Atlantico',    '2020-07-20', 'active'),
('STU017', 'David',      'Morales',    'M', '2002-03-22', 'd.morales@student.edu',    'Medellin',    'Antioquia',    '2022-07-20', 'active'),
('STU018', 'Paula',      'Ortiz',      'F', '2000-12-01', 'p.ortiz@student.edu',      'Bogota',      'Cundinamarca', '2019-01-20', 'graduated'),
('STU019', 'Felipe',     'Gutierrez',  'M', '2001-09-14', 'f.gutierrez@student.edu',  'Pereira',     'Risaralda',    '2021-01-20', 'active'),
('STU020', 'Natalia',    'Rojas',      'F', '2002-05-30', 'n.rojas@student.edu',      'Manizales',   'Caldas',       '2022-01-20', 'active'),
('STU021', 'Miguel',     'Reyes',      'M', '2001-04-07', 'm.reyes@student.edu',      'Bogota',      'Cundinamarca', '2020-01-20', 'active'),
('STU022', 'Daniela',    'Herrera',    'F', '2000-11-19', 'd.herrera@student.edu',    'Cali',        'Valle',        '2019-07-20', 'graduated'),
('STU023', 'Jorge',      'Mendoza',    'M', '2002-07-08', 'j.mendoza@student.edu',    'Bogota',      'Cundinamarca', '2022-07-20', 'active'),
('STU024', 'Andrea',     'Ruiz',       'F', '2001-02-25', 'a.ruiz@student.edu',       'Medellin',    'Antioquia',    '2020-07-20', 'active'),
('STU025', 'Ricardo',    'Pena',       'M', '2000-06-11', 'r.pena@student.edu',       'Bogota',      'Cundinamarca', '2019-01-20', 'suspended'),
('STU026', 'Lucia',      'Silva',      'F', '2002-09-03', 'l.silva@student.edu',      'Cartagena',   'Bolivar',      '2023-01-20', 'active'),
('STU027', 'Santiago',   'Munoz',      'M', '2001-08-21', 's.munoz@student.edu',      'Bucaramanga', 'Santander',    '2021-07-20', 'active'),
('STU028', 'Elena',      'Romero',     'F', '2002-12-16', 'e.romero@student.edu',     'Bogota',      'Cundinamarca', '2023-01-20', 'active'),
('STU029', 'Oscar',      'Cruz',       'M', '2001-03-04', 'o.cruz@student.edu',       'Medellin',    'Antioquia',    '2020-01-20', 'active'),
('STU030', 'Sara',       'Navarro',    'F', '2000-10-27', 's.navarro@student.edu',    'Cali',        'Valle',        '2019-07-20', 'graduated'),
('STU031', 'Diego',      'Cardenas',   'M', '2002-06-19', 'd.cardenas@student.edu',   'Bogota',      'Cundinamarca', '2023-07-20', 'active'),
('STU032', 'Carolina',   'Ospina',     'F', '2001-01-23', 'c.ospina@student.edu',     'Pereira',     'Risaralda',    '2020-01-20', 'active'),
('STU033', 'Esteban',    'Valencia',   'M', '2002-04-09', 'e.valencia@student.edu',   'Bogota',      'Cundinamarca', '2023-01-20', 'active'),
('STU034', 'Angela',     'Mejia',      'F', '2001-11-12', 'a.mejia@student.edu',      'Medellin',    'Antioquia',    '2021-07-20', 'active'),
('STU035', 'Tomas',      'Gil',        'M', '2000-05-06', 't.gil@student.edu',        'Cali',        'Valle',        '2019-01-20', 'graduated'),
('STU036', 'Juliana',    'Pardo',      'F', '2002-08-28', 'j.pardo@student.edu',      'Bogota',      'Cundinamarca', '2023-07-20', 'active'),
('STU037', 'Cristian',   'Aguilar',    'M', '2001-07-15', 'c.aguilar@student.edu',    'Barranquilla','Atlantico',    '2021-01-20', 'active'),
('STU038', 'Vanessa',    'Lozano',     'F', '2002-10-20', 'v.lozano@student.edu',     'Bogota',      'Cundinamarca', '2024-01-20', 'active'),
('STU039', 'Adrian',     'Marin',      'M', '2001-12-31', 'a.marin@student.edu',      'Medellin',    'Antioquia',    '2022-01-20', 'active'),
('STU040', 'Paola',      'Jimenez',    'F', '2000-03-08', 'p.jimenez@student.edu',    'Bogota',      'Cundinamarca', '2019-01-20', 'withdrawn'),
('STU041', 'Hugo',       'Suarez',     'M', '2002-11-04', 'h.suarez@student.edu',     'Cartagena',   'Bolivar',      '2024-01-20', 'active'),
('STU042', 'Monica',     'Duarte',     'F', '2001-05-16', 'm.duarte@student.edu',     'Cali',        'Valle',        '2021-01-20', 'active'),
('STU043', 'Pablo',      'Camacho',    'M', '2002-02-09', 'p.camacho@student.edu',    'Bogota',      'Cundinamarca', '2024-07-20', 'active'),
('STU044', 'Diana',      'Acosta',     'F', '2001-09-22', 'd.acosta@student.edu',     'Medellin',    'Antioquia',    '2022-07-20', 'active'),
('STU045', 'Ivan',       'Beltran',    'M', '2000-01-14', 'i.beltran@student.edu',    'Bogota',      'Cundinamarca', '2019-07-20', 'graduated'),
('STU046', 'Claudia',    'Arias',      'F', '2002-07-03', 'c.arias@student.edu',      'Bucaramanga', 'Santander',    '2024-01-20', 'active'),
('STU047', 'Fernando',   'Ochoa',      'M', '2001-04-26', 'f.ochoa@student.edu',      'Bogota',      'Cundinamarca', '2022-01-20', 'active'),
('STU048', 'Adriana',    'Molina',     'F', '2002-06-08', 'a.molina@student.edu',     'Pereira',     'Risaralda',    '2024-07-20', 'active'),
('STU049', 'Roberto',    'Serrano',    'M', '2001-08-19', 'r.serrano@student.edu',    'Cali',        'Valle',        '2023-01-20', 'active'),
('STU050', 'Lorena',     'Vega',       'F', '2002-12-25', 'l.vega@student.edu',       'Bogota',      'Cundinamarca', '2025-01-20', 'active');

-- ============================================================
-- Enrollments (sample data across semesters)
-- ============================================================
INSERT INTO fact_enrollment (student_id, course_id, professor_id, semester_id, classroom_id, final_grade, attendance_pct, status, credits)
SELECT
    s.id AS student_id,
    c.id AS course_id,
    p.id AS professor_id,
    sem.id AS semester_id,
    cl.id AS classroom_id,
    ROUND((RANDOM() * 2 + 3)::NUMERIC, 2) AS final_grade,  -- 3.00 to 5.00
    ROUND((RANDOM() * 30 + 70)::NUMERIC, 2) AS attendance_pct,  -- 70% to 100%
    CASE WHEN RANDOM() > 0.15 THEN 'passed' ELSE 'failed' END AS status,
    c.credits
FROM (
    -- Generate student-course combinations
    SELECT s.student_id AS id, ROW_NUMBER() OVER (ORDER BY s.student_id) AS rn
    FROM dim_student s WHERE s.status IN ('active', 'graduated')
    LIMIT 40
) s
CROSS JOIN LATERAL (
    SELECT course_id AS id, credits,
           ROW_NUMBER() OVER (ORDER BY RANDOM()) AS crn
    FROM dim_course
    LIMIT 4
) c
CROSS JOIN LATERAL (
    SELECT professor_id AS id FROM dim_professor ORDER BY RANDOM() LIMIT 1
) p
CROSS JOIN LATERAL (
    SELECT semester_id AS id FROM dim_semester WHERE semester_code IN ('2025-1', '2025-2', '2026-1') ORDER BY RANDOM() LIMIT 1
) sem
CROSS JOIN LATERAL (
    SELECT classroom_id AS id FROM dim_classroom ORDER BY RANDOM() LIMIT 1
) cl;

-- Update failed enrollments with lower grades
UPDATE fact_enrollment SET final_grade = ROUND((RANDOM() * 1.5 + 1)::NUMERIC, 2) WHERE status = 'failed';

-- ============================================================
-- Academic Performance (aggregate per student per semester)
-- ============================================================
INSERT INTO fact_academic_performance (student_id, program_id, semester_id, gpa, cumulative_gpa, credits_taken, credits_passed, credits_failed, courses_taken, courses_passed, courses_failed)
SELECT
    e.student_id,
    (SELECT program_id FROM dim_program ORDER BY RANDOM() LIMIT 1),
    e.semester_id,
    ROUND(AVG(e.final_grade)::NUMERIC, 2) AS gpa,
    ROUND(AVG(e.final_grade)::NUMERIC, 2) AS cumulative_gpa,
    SUM(e.credits)::SMALLINT AS credits_taken,
    SUM(CASE WHEN e.status = 'passed' THEN e.credits ELSE 0 END)::SMALLINT AS credits_passed,
    SUM(CASE WHEN e.status = 'failed' THEN e.credits ELSE 0 END)::SMALLINT AS credits_failed,
    COUNT(*)::SMALLINT AS courses_taken,
    COUNT(*) FILTER (WHERE e.status = 'passed')::SMALLINT AS courses_passed,
    COUNT(*) FILTER (WHERE e.status = 'failed')::SMALLINT AS courses_failed
FROM fact_enrollment e
GROUP BY e.student_id, e.semester_id
ON CONFLICT (student_id, program_id, semester_id) DO NOTHING;

-- ============================================================
-- Financial records
-- ============================================================
INSERT INTO fact_financial (student_id, program_id, semester_id, tuition_amount, scholarship, discount, amount_paid, balance, payment_method, payment_status)
SELECT
    s.student_id,
    p.program_id,
    sem.semester_id,
    base_tuition,
    scholarship,
    discount,
    amount_paid,
    (base_tuition - scholarship - discount - amount_paid) AS balance,
    payment_method,
    CASE
        WHEN (base_tuition - scholarship - discount - amount_paid) <= 0 THEN 'paid'
        WHEN amount_paid > 0 THEN 'partial'
        ELSE 'pending'
    END AS payment_status
FROM dim_student s
CROSS JOIN LATERAL (
    SELECT program_id FROM dim_program ORDER BY RANDOM() LIMIT 1
) p
CROSS JOIN LATERAL (
    SELECT semester_id FROM dim_semester WHERE semester_code = '2026-1' LIMIT 1
) sem
CROSS JOIN LATERAL (
    SELECT
        ROUND((RANDOM() * 3000000 + 2000000)::NUMERIC, 2) AS base_tuition,
        CASE WHEN RANDOM() > 0.7 THEN ROUND((RANDOM() * 1000000)::NUMERIC, 2) ELSE 0 END AS scholarship,
        CASE WHEN RANDOM() > 0.8 THEN ROUND((RANDOM() * 500000)::NUMERIC, 2) ELSE 0 END AS discount,
        ROUND((RANDOM() * 4000000 + 500000)::NUMERIC, 2) AS amount_paid,
        (ARRAY['cash','card','transfer','loan'])[FLOOR(RANDOM()*4+1)] AS payment_method
) vals
WHERE s.status = 'active';

-- ============================================================
-- Research output
-- ============================================================
INSERT INTO fact_research (professor_id, department_id, semester_id, publications, citations, projects_active, funding_amount, research_type)
SELECT
    p.professor_id,
    d.department_id,
    sem.semester_id,
    FLOOR(RANDOM() * 5)::SMALLINT AS publications,
    FLOOR(RANDOM() * 50)::INT AS citations,
    FLOOR(RANDOM() * 3 + 1)::SMALLINT AS projects_active,
    ROUND((RANDOM() * 50000000)::NUMERIC, 2) AS funding_amount,
    (ARRAY['journal','conference','book_chapter','patent'])[FLOOR(RANDOM()*4+1)] AS research_type
FROM dim_professor p
CROSS JOIN LATERAL (
    SELECT department_id FROM dim_department ORDER BY RANDOM() LIMIT 1
) d
CROSS JOIN LATERAL (
    SELECT semester_id FROM dim_semester ORDER BY RANDOM() LIMIT 1
) sem;
