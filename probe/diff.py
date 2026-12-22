import sys


def seconds(text):
    total = 0.0
    for part in text.split(":"):
        total = total * 60 + float(part)
    return total


def read(path):
    found = {}
    for line in open(path):
        pid, time, name = line.split(None, 2)
        found[pid] = (seconds(time), name.strip().split("/")[-1])
    return found


before, after = read("a.txt"), read("b.txt")
spent = [(after[p][0] - before.get(p, (0, ""))[0], after[p][1]) for p in after]
top = sorted(spent, reverse=True)[:7]
total = sum(value for value, _ in spent)
print(f"PROBE {sys.argv[1]}: total {total / float(sys.argv[2]) * 100:.0f}% of one core:", end=" ")
print(", ".join(f"{name} {value / float(sys.argv[2]) * 100:.0f}%" for value, name in top))
