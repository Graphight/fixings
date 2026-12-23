from toolshed.clock import today


def record(conn):
    """Keep this month's numbers for the yearly grant report."""
    month = today()[:7]
    conn.execute(
        """
        INSERT INTO figures (month, members, loans, income) VALUES (
            :month,
            (SELECT COUNT(DISTINCT member_id) FROM terms WHERE :today BETWEEN starts_on AND ends_on),
            (SELECT COUNT(*) FROM loans WHERE borrowed_on LIKE :month || '%'),
            (SELECT COALESCE(SUM(price), 0) FROM terms WHERE starts_on LIKE :month || '%')
        )
        ON CONFLICT (month) DO UPDATE SET
            members = MAX(members, excluded.members), loans = excluded.loans, income = excluded.income
        """,
        {"month": month, "today": today()},
    )
