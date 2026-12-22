-- PostgreSQL. Untested design.
CREATE TABLE applications (
    id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    student_id   BIGINT NOT NULL,
    job_id       BIGINT NOT NULL,
    status       TEXT NOT NULL DEFAULT 'submitted'
                 CHECK (status IN ('submitted','shortlisted','rejected','withdrawn')),
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT one_application_per_job UNIQUE (student_id, job_id)
);

CREATE INDEX idx_job_latest
    ON applications (job_id, submitted_at DESC, id DESC);

-- Insert ($1 = student, $2 = job). Safe under concurrent retries.
INSERT INTO applications (student_id, job_id)
VALUES ($1, $2)
ON CONFLICT (student_id, job_id) DO NOTHING
RETURNING id, status, submitted_at;

-- No row returned means it already exists:
-- run this next and return it as success.
SELECT id, status, submitted_at
FROM applications
WHERE student_id = $1 AND job_id = $2;

-- Latest 20 applications for one job
SELECT id, student_id, status, submitted_at
FROM applications
WHERE job_id = $1
ORDER BY submitted_at DESC, id DESC
LIMIT 20;

-- Index reason: it filters by job_id and is already sorted newest first,
-- so PostgreSQL can stop after 20 rows instead of sorting all rows.

-- Restore test plan:
-- 1. Point-in-time restore into a NEW, isolated database.
-- 2. Compare row counts and latest submitted_at at the restore time.
-- 3. Check the unique constraint and index exist; run the queries above.
-- 4. Record time taken and data gap, then delete the test database.
