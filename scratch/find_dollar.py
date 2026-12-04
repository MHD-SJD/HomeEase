import os

def check_folder(folder, extensions):
    print(f"=== Checking {folder} ===")
    for root, dirs, files in os.walk(folder):
        for f in files:
            if any(f.endswith(ext) for ext in extensions):
                filepath = os.path.join(root, f)
                with open(filepath, 'r', encoding='utf-8', errors='ignore') as fp:
                    for idx, line in enumerate(fp, 1):
                        if r'\$' in line or '"$' in line or "'$" in line or 'USD' in line:
                            # skip string interpolations like "${something}" or "$variable"
                            # check if it looks like currency: \$, "$ ", '$ ', '$1', etc.
                            if any(curr in line for curr in [r'\$', '"$', "'$", 'USD', '$ ']):
                                print(f"{filepath}:{idx}: {line.strip()}")

check_folder('customer/lib', ['.dart'])
check_folder('admin/src', ['.jsx', '.js'])
