#!/usr/bin/env python3
"""Model logiki boot.cmd.in (nie U-Boot, ale 1:1 te same gałęzie) - sprawdza scenariusze rollbacku/rescue."""
def boot(env, healthy):
    env.setdefault("active", "A"); env.setdefault("bootcount", 0)
    env.setdefault("upgrade_available", 0); env.setdefault("bootlimit", 3)
    env["bootcount"] += 1
    if env["bootcount"] > env["bootlimit"]:
        if env["upgrade_available"] == 1:
            env["active"] = "B" if env["active"] == "A" else "A"
            env["upgrade_available"] = 0; env["bootcount"] = 1; slot = env["active"]
        else: slot = "R"
    else: slot = env["active"]
    if slot != "R" and healthy.get(slot, True):          # ota-confirm.service po udanym starcie
        env["bootcount"] = 0; env["upgrade_available"] = 0
    return slot

def run(name, env, healthy, n, expect):
    seq = [boot(env, healthy) for _ in range(n)]
    assert seq == expect, f"{name}: {seq} != {expect}"; print("PASS:", name, "".join(seq))

run("normalny start", {}, {}, 3, list("AAA"))
run("udana aktualizacja A->B", {"active":"B","bootcount":0,"upgrade_available":1}, {}, 3, list("BBB"))
run("zła aktualizacja (B nie startuje) => rollback do A", {"active":"B","bootcount":0,"upgrade_available":1}, {"B":False}, 7, list("BBB")+list("AAAA"))
e={"active":"B","bootcount":0,"upgrade_available":1}; run("po rollbacku env", e, {"B":False}, 4, list("BBBA")); assert e["active"]=="A" and e["upgrade_available"]==0
run("oba sloty zepsute => rescue", {"active":"B","bootcount":0,"upgrade_available":1}, {"A":False,"B":False}, 9, list("BBB")+list("AAA")+list("RRR"))
print("OK")
