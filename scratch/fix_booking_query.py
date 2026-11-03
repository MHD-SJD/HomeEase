with open("backend/app/routers/bookings.py", "r", encoding="utf-8") as f:
    text = f.read()

text = text.replace("AND scheduled_date = $3::date", "AND scheduled_date = $3")

with open("backend/app/routers/bookings.py", "w", encoding="utf-8") as f:
    f.write(text)

print("bookings.py query fixed.")

