import csv
from pathlib import Path

WIDTH = 388
TOTAL_FAULTS = WIDTH * 2

ROOT = Path(__file__).resolve().parents[2]
REPORT_DIR = ROOT / "reports" / "dft"
REPORT_DIR.mkdir(parents=True, exist_ok=True)

patterns = {
    "P001": "1" * WIDTH,
    "P002": "0" * WIDTH
}

# Export test patterns
with open(REPORT_DIR / "test_patterns.csv",
          "w", newline="") as file:

    writer = csv.writer(file)

    writer.writerow([
        "Pattern_ID",
        "Width",
        "Binary_Vector",
        "Hex_Vector"
    ])

    for pattern_id, vector in patterns.items():

        writer.writerow([
            pattern_id,
            WIDTH,
            vector,
            format(int(vector, 2), "097X")
        ])

# Generate fault-to-pattern mapping
with open(REPORT_DIR / "atpg_fault_mapping.csv",
          "w", newline="") as file:

    writer = csv.writer(file)

    writer.writerow([
        "Fault_Index",
        "Fault_Type",
        "Pattern_ID",
        "Expected_Bit",
        "Faulty_Bit"
    ])

    for fault_type in range(2):

        for bit_index in range(WIDTH):

            if fault_type == 0:
                pattern_id = "P001"
                expected = 1
                faulty = 0
            else:
                pattern_id = "P002"
                expected = 0
                faulty = 1

            writer.writerow([
                bit_index,
                f"SA{fault_type}",
                pattern_id,
                expected,
                faulty
            ])

# Export binary vectors
with open(REPORT_DIR / "test_patterns.mem",
          "w") as file:

    for vector in patterns.values():
        file.write(vector + "\n")

print("--------------------------------")
print("AUTOMATED TEST PATTERN GENERATION")
print("--------------------------------")
print(f"SCAN WIDTH         : {WIDTH}")
print(f"TARGETED FAULTS    : {TOTAL_FAULTS}")
print(f"SA0 FAULTS         : {WIDTH}")
print(f"SA1 FAULTS         : {WIDTH}")
print(f"GENERATED PATTERNS : {len(patterns)}")
print(f"MAPPED FAULTS      : {TOTAL_FAULTS}")
print("--------------------------------")
print("TEST PATTERN GENERATION COMPLETED")
print("--------------------------------")