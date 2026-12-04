with open("backend/app/routers/auth.py", "rb") as f:
    raw = f.read()

text = raw.replace(b"\r\r\n", b"\n").replace(b"\r\n", b"\n").decode("utf-8")

old_code = """    # 4. Insert into users table with approval workflow
    initial_approval = "approved" if role == "admin" else "pending"
    initial_active = True if role == "admin" else False"""

new_code = """    # 4. Insert into users table with approval workflow
    # Customer and Admin are approved immediately without needing admin approval.
    # Service Provider MUST be approved by Admin before they can log in!
    initial_approval = "pending" if role == "service_provider" else "approved"
    initial_active = False if role == "service_provider" else True"""

assert old_code in text, "old_code not found in auth.py"
text = text.replace(old_code, new_code)

with open("backend/app/routers/auth.py", "w", encoding="utf-8", newline="\n") as f:
    f.write(text)

print("auth.py updated successfully!")

