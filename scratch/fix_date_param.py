import re

with open("backend/app/routers/profiles.py", "r", encoding="utf-8") as f:
    content = f.read()

# Replace in profiles.py
old_code = """        if check_date:
            busy_row = await fetch_one(
                \"\"\"
                SELECT id, service_title, status, scheduled_time
                FROM bookings
                WHERE (provider_profile_id = $1 OR caregiver_name = $2)
                  AND scheduled_date = $3::date
                  AND status IN ('Requested', 'Confirmed', 'In Progress')
                LIMIT 1
                \"\"\",
                prov_id,
                full_name,
                check_date,
            )"""

new_code = """        if check_date:
            from datetime import datetime as dt_parser
            try:
                parsed_d = dt_parser.strptime(check_date, "%Y-%m-%d").date()
            except Exception:
                parsed_d = None

            if parsed_d:
                busy_row = await fetch_one(
                    \"\"\"
                    SELECT id, service_title, status, scheduled_time
                    FROM bookings
                    WHERE (provider_profile_id::text = $1 OR caregiver_name = $2)
                      AND scheduled_date = $3
                      AND status IN ('Requested', 'Confirmed', 'In Progress')
                    LIMIT 1
                    \"\"\",
                    prov_id,
                    full_name,
                    parsed_d,
                )
            else:
                busy_row = None"""

old_code_get = """    if check_date:
        busy_row = await fetch_one(
            \"\"\"
            SELECT id, service_title, status, scheduled_time
            FROM bookings
            WHERE (provider_profile_id = $1 OR caregiver_name = $2)
              AND scheduled_date = $3::date
              AND status IN ('Requested', 'Confirmed', 'In Progress')
            LIMIT 1
            \"\"\",
            prov_id,
            full_name,
            check_date,
        )"""

new_code_get = """    if check_date:
        from datetime import datetime as dt_parser
        try:
            parsed_d = dt_parser.strptime(check_date, "%Y-%m-%d").date()
        except Exception:
            parsed_d = None

        if parsed_d:
            busy_row = await fetch_one(
                \"\"\"
                SELECT id, service_title, status, scheduled_time
                FROM bookings
                WHERE (provider_profile_id::text = $1 OR caregiver_name = $2)
                  AND scheduled_date = $3
                  AND status IN ('Requested', 'Confirmed', 'In Progress')
                LIMIT 1
                \"\"\",
                prov_id,
                full_name,
                parsed_d,
            )
        else:
            busy_row = None"""

norm = content.replace("\r\n", "\n")
assert old_code.replace("\r\n", "\n") in norm, "old_code not found"
norm = norm.replace(old_code.replace("\r\n", "\n"), new_code.replace("\r\n", "\n"))

assert old_code_get.replace("\r\n", "\n") in norm, "old_code_get not found"
norm = norm.replace(old_code_get.replace("\r\n", "\n"), new_code_get.replace("\r\n", "\n"))

with open("backend/app/routers/profiles.py", "w", encoding="utf-8") as f:
    f.write(norm)

print("profiles.py date parsing fixed successfully!")

