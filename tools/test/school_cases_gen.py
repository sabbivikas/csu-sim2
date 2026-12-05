#!/usr/bin/env python3
"""Writes tests/econ/school_cases.json: the school rules' shared test vectors (run by tests/test_econ_rules.gd,
tools/test/school_rules_test.mjs and relay/test/rules.test.mjs). Every expected value below is stated by hand from
the rules in docs/overnight/school.md; only the exam answer keys are read from the generator (node), since the
fixture test checks that generator separately.
    python3 tools/test/school_cases_gen.py"""
import json, subprocess, copy, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
E = 1796360400
WEEK = 86400.0
DAY = WEEK / 7
HOUR = DAY / 24


def T(sem, week, dow, hour):
    """Real unix time of a college moment (dow 0 = Mon), rounded to the second."""
    return int(round(E + (sem - 1) * 15 * WEEK + (week - 1) * WEEK + dow * DAY + hour * HOUR))


def player(school=None, lease="u1"):
    return {"id": "p1", "name": "Ana", "origin": "domestic", "money": 200000, "created": E, "lease": lease,
            "housing": {}, "jobs": {}, "school": school or {}, "ledger": []}


def world(school=None, lease="u1"):
    return {"players": {"p1": player(school, lease)}, "units": {}, "groups": {}}


ACT = {"code": "ACT 221", "title": "Intro to Financial Acct", "sect": "1", "days": [1, 3, 5], "start": 550 / 60,
       "end": 600 / 60, "room": "BU 202", "credits": 3}
PSY = {"code": "PSY 101", "title": "Intro to Psychology", "sect": "2", "days": [2, 4], "start": 750 / 60,
       "end": 825 / 60, "room": "BH 201", "credits": 3}
CIS = {"code": "CIS 524", "title": "Comparative Program Languages", "sect": "2", "days": [2, 4], "start": 990 / 60,
       "end": 1065 / 60, "room": "BH 418", "credits": 3}
LAB = {"code": "LAB", "title": "Research block", "days": [1, 2, 3, 4, 5], "start": 13.5, "end": 14.5, "room": "BH 201",
       "credits": 9, "kind": "research"}


def rec(**kw):
    r = {"on": 0, "late": 0, "miss": 0, "hwDue": 0, "hwDone": 0, "hwMiss": 0, "ex": {}}
    r.update(kw)
    return r


def school(level="undergrad", sem=1, items=None, recs=None, **kw):
    items = items if items is not None else [ACT, PSY]
    s = {"level": level, "subject": "ACT" if level == "undergrad" else "CIS", "need": {"undergrad": 120, "masters": 32, "phd": 90, "": 0}[level],
         "min10": 20 if level == "undergrad" else 30, "sem": sem, "items": copy.deepcopy(items),
         "rec": recs if recs is not None else {it["code"]: rec() for it in items}, "done": {}, "open": {}, "hist": [],
         "credits": 0, "att_cr": 0, "qp10": 0, "standing": "good", "susp_until": 0, "walked": 0, "degrees": [], "last": {}}
    s.update(kw)
    return s


A_REC = rec(on=30, hwDone=30, ex={"q3": 100, "q6": 100, "mid": 100, "q10": 100, "q13": 100, "fin": 100})
F_REC = rec(on=10, miss=20, hwDone=5, hwMiss=5)
D_REC = rec(on=30, hwDone=30, ex={"q3": 60, "q6": 60, "mid": 60, "q10": 60, "q13": 60, "fin": 50})    # 66.5 -> D
C_REC = rec(on=30, hwDone=30, ex={"q3": 70, "q6": 70, "mid": 70, "q10": 70, "q13": 70, "fin": 60})    # 74 -> C
G_F_REC = rec(on=30, hwDone=30, ex={"q3": 50, "q6": 50, "mid": 50, "q10": 50, "q13": 50, "fin": 50})  # 62.5

cases = []


def case(name, w, action, params, now, ok=True, error=None, paths=None):
    c = {"name": name, "world": w, "pid": "p1", "action": action, "params": params, "now": now, "expect": {"ok": ok}}
    if error is not None:
        c["expect"]["error"] = error
    if paths:
        c["expect"]["paths"] = paths
    cases.append(c)


S = "players.p1.school."
mon8 = T(1, 1, 0, 8.0)
enr = {"level": "undergrad", "subject": "ACT", "items": [{"code": "ACT 221", "sect": "1"}, {"code": "PSY 101", "sect": "2"}]}

# ---- enroll ----
case("enroll: two real sections", world(), "school.enroll", enr, mon8, paths={
    S + "level": "undergrad", S + "subject": "ACT", S + "sem": 1, S + "need": 120, S + "min10": 20,
    S + "items.0.room": "BU 202", S + "items.0.days": [1, 3, 5], S + "items.0.credits": 3, S + "items.1.room": "BH 201",
    S + "rec.ACT 221.on": 0, S + "standing": "good"})
case("enroll: needs a lease", world(lease=""), "school.enroll", enr, mon8, ok=False, error="find housing first")
case("enroll: unknown level", world(), "school.enroll", dict(enr, level="sophomore"), mon8, ok=False, error="unknown level")
case("enroll: graduate course as undergrad", world(), "school.enroll",
     {"level": "undergrad", "subject": "CIS", "items": [{"code": "CIS 524", "sect": "2"}]}, mon8, ok=False,
     error="CIS 524 is not a undergrad course")
case("enroll: clash", world(), "school.enroll",
     {"level": "undergrad", "subject": "ACT", "items": [{"code": "ACT 221", "sect": "1"}, {"code": "ACT 222", "sect": "2"}]},
     mon8, ok=False, error="ACT 221 clashes with ACT 222")
case("enroll: same course twice", world(), "school.enroll",
     {"level": "undergrad", "subject": "ACT", "items": [{"code": "ACT 221", "sect": "1"}, {"code": "ACT 221", "sect": "2"}]},
     mon8, ok=False, error="ACT 221 twice")
case("enroll: no such section", world(), "school.enroll",
     {"level": "undergrad", "subject": "ACT", "items": [{"code": "ACT 221", "sect": "99"}]}, mon8, ok=False,
     error="ACT 221 has no section 99")
case("enroll: unknown course", world(), "school.enroll",
     {"level": "undergrad", "subject": "ACT", "items": [{"code": "XYZ 101", "sect": "1"}]}, mon8, ok=False,
     error="unknown course XYZ 101")
case("enroll: research block is for PhD students", world(), "school.enroll",
     {"level": "undergrad", "subject": "ACT", "items": [{"code": "LAB"}]}, mon8, ok=False, error="LAB is for PhD students")
case("enroll: nothing picked", world(), "school.enroll", dict(enr, items=[]), mon8, ok=False, error="pick 1 to 6 classes")
case("enroll: section picked by start time too (MTH 181 section 1 meets twice)", world(), "school.enroll",
     {"level": "undergrad", "subject": "MTH", "items": [{"code": "MTH 181", "sect": "1", "start": 605}]}, mon8,
     paths={S + "items.0.start": 605 / 60, S + "items.0.credits": 4, S + "need": 120})
case("enroll: master's in CIS needs 32 credits (Master of Computer Science)", world(), "school.enroll",
     {"level": "masters", "subject": "CIS", "items": [{"code": "CIS 524", "sect": "2"}]}, mon8,
     paths={S + "need": 32, S + "min10": 30, S + "level": "masters"})
case("enroll: PhD with research block", world(), "school.enroll",
     {"level": "phd", "subject": "CIS", "items": [{"code": "LAB", "room": "BH 418"}]}, mon8,
     paths={S + "need": 90, S + "items.0.kind": "research", S + "items.0.credits": 9, S + "items.0.room": "BH 418"})
case("enroll: course already passed", world(school(sem=0, items=[], recs={}, hist=[[1, "ACT 221", 3, "A", 40, 100, 1]], credits=3, att_cr=3, qp10=120)),
     "school.enroll", enr, T(2, 1, 0, 8.0), ok=False, error="ACT 221 already passed")
# Old counts are clamped to 45 and (review 4 Dec 2026, finding 8) to the meetings held so far this semester; homework
# to the meetings attended. Wednesday 12:00 of week 3: ACT 221 (Mon/Wed/Fri 9:10-10:00) has met 2 x 3 + Mon + Wed = 8
# times; PSY 101 (Tue/Thu 12:30-13:45) 2 x 2 + Tue = 5 times.
case("enroll: old csu.school.v2 counts carried over once, clamped to the meetings held so far", world(), "school.enroll",
     dict(enr, legacy={"ACT 221": {"on": 99, "late": 2, "hwDue": 5, "hwDone": 3}, "NOPE 1": {"on": 3},
                       "PSY 101": {"on": 3, "late": 1, "miss": 4, "hwDone": 9, "hwMiss": 2, "hwDue": 1}}), T(1, 3, 2, 12.0),
     paths={S + "rec.ACT 221": rec(on=8, hwDone=3, hwDue=1), S + "rec.PSY 101": rec(on=3, late=1, miss=1, hwDone=4)})
case("enroll: old counts at the start of the semester count nothing (no class has met)", world(), "school.enroll",
     dict(enr, legacy={"ACT 221": {"on": 99, "late": 2, "hwDue": 5, "hwDone": 3}}), mon8,
     paths={S + "rec.ACT 221": rec(), S + "rec.PSY 101": rec()})
case("enroll: a class that has not ended yet today does not count", world(), "school.enroll",
     dict(enr, legacy={"ACT 221": {"on": 5}}), T(1, 2, 0, 9.5), paths={S + "rec.ACT 221.on": 3})
case("enroll: old counts still clamped to 45 at the end of the semester", world(), "school.enroll",
     dict(enr, legacy={"ACT 221": {"on": 99, "hwDone": 99}}), T(1, 15, 6, 23.0),
     paths={S + "rec.ACT 221.on": 45, S + "rec.ACT 221.hwDone": 45, S + "rec.ACT 221.hwDue": 0})
case("enroll: old counts only for a fresh record", world(school(sem=0, items=[], recs={}, hist=[[1, "PSY 101", 3, "B", 30, 85, 1]], credits=3, att_cr=3, qp10=90)),
     "school.enroll", dict(enr, items=[{"code": "ACT 221", "sect": "1"}], legacy={"ACT 221": {"on": 3}}), T(2, 3, 2, 12.0),
     paths={S + "rec.ACT 221.on": 0})
case("enroll: dropping a started course leaves a W", world(school(recs={"ACT 221": rec(on=2), "PSY 101": rec()})),
     "school.enroll", {"level": "undergrad", "subject": "ACT", "items": [{"code": "PSY 101", "sect": "2"}]}, T(1, 2, 0, 8.0),
     paths={S + "hist.0": [1, "ACT 221", 3, "W", -1, 0, 0], S + "items.0.code": "PSY 101", S + "credits": 0})
# Review 4 Dec 2026: a W'd course could be re-added the same semester with a fresh record and its exams retaken.
case("enroll: a course withdrawn this semester cannot be re-added",
     world(school(items=[PSY], recs={"PSY 101": rec()}, hist=[[1, "ACT 221", 3, "W", -1, 0, 0]])), "school.enroll", enr,
     T(1, 3, 0, 8.0), ok=False, error="ACT 221: you withdrew from it this semester")
case("enroll: a course withdrawn in an earlier semester can be taken again",
     world(school(sem=0, items=[], recs={}, hist=[[1, "ACT 221", 3, "W", -1, 0, 0]])), "school.enroll", enr,
     T(2, 1, 0, 8.0), paths={S + "items.0.code": "ACT 221", S + "sem": 2})
case("enroll: dropping a course after opening its exam leaves a W",
     world(school(open={"code": "ACT 221", "exam": "q3", "sem": 1, "at": T(1, 3, 0, 7.0)})), "school.enroll",
     {"level": "undergrad", "subject": "ACT", "items": [{"code": "PSY 101", "sect": "2"}]}, T(1, 3, 0, 8.0),
     paths={S + "hist.0": [1, "ACT 221", 3, "W", -1, 0, 0], S + "open": {}})
case("enroll: a new semester closes the old one first", world(school(recs={"ACT 221": A_REC, "PSY 101": A_REC})),
     "school.enroll", {"level": "undergrad", "subject": "ACT", "items": [{"code": "ACT 222", "sect": "2"}]}, T(2, 1, 0, 8.0),
     paths={S + "credits": 6, S + "sem": 2, S + "items.0.code": "ACT 222", S + "hist.1.1": "PSY 101"})

# ---- attend ----
case("attend: on time, homework set", world(school()), "school.attend", {"code": "ACT 221"}, T(1, 2, 0, 9 + 12 / 60),
     paths={S + "rec.ACT 221.on": 1, S + "rec.ACT 221.hwDue": 1, S + "done.2|1|ACT 221": 1})
case("attend: up to 5 min early counts", world(school()), "school.attend", {"code": "ACT 221"}, T(1, 2, 0, 9 + 6 / 60),
     paths={S + "rec.ACT 221.on": 1})
case("attend: too early", world(school()), "school.attend", {"code": "ACT 221"}, T(1, 2, 0, 9.0), ok=False, error="not class time")
case("attend: late after 10 min", world(school()), "school.attend", {"code": "ACT 221"}, T(1, 2, 0, 9 + 25 / 60),
     paths={S + "rec.ACT 221.late": 1, S + "rec.ACT 221.on": 0})
case("attend: after the end", world(school()), "school.attend", {"code": "ACT 221"}, T(1, 2, 0, 10.2), ok=False, error="not class time")
case("attend: no class today (Tuesday)", world(school()), "school.attend", {"code": "ACT 221"}, T(1, 2, 1, 9.5), ok=False, error="no class today")
case("attend: Thursday class on Thursday", world(school()), "school.attend", {"code": "PSY 101"}, T(1, 4, 3, 12.6),
     paths={S + "rec.PSY 101.on": 1, S + "done.4|4|PSY 101": 1})
case("attend: counted once", world(school(done={"2|1|ACT 221": 1})), "school.attend", {"code": "ACT 221"}, T(1, 2, 0, 9.3),
     ok=False, error="already counted")
case("attend: old homework missed at the next class", world(school(recs={"ACT 221": rec(on=1, hwDue=1), "PSY 101": rec()})),
     "school.attend", {"code": "ACT 221"}, T(1, 2, 2, 9.2), paths={S + "rec.ACT 221.hwMiss": 1, S + "rec.ACT 221.hwDue": 1, S + "rec.ACT 221.on": 2})
case("attend: missed once it is over", world(school()), "school.attend", {"code": "ACT 221", "missed": True}, T(1, 2, 0, 10.5),
     paths={S + "rec.ACT 221.miss": 1, S + "done.2|1|ACT 221": 2})
case("attend: missed before the end", world(school()), "school.attend", {"code": "ACT 221", "missed": True}, T(1, 2, 0, 9.5),
     ok=False, error="class not over")
case("attend: not in the timetable", world(school()), "school.attend", {"code": "CHM 151"}, T(1, 2, 0, 9.5), ok=False, error="not in your timetable")
case("attend: enrolled last semester only", world(school()), "school.attend", {"code": "ACT 221"}, T(2, 2, 0, 9.5),
     ok=False, error="not enrolled this semester")

# ---- homework ----
case("homework: one done", world(school(recs={"ACT 221": rec(on=1, hwDue=1), "PSY 101": rec()})), "school.homework", {},
     T(1, 2, 1, 15.0), paths={S + "rec.ACT 221.hwDue": 0, S + "rec.ACT 221.hwDone": 1})
case("homework: none due", world(school()), "school.homework", {}, T(1, 2, 1, 15.0), ok=False, error="no homework due")
case("homework: by course", world(school(recs={"ACT 221": rec(hwDue=1), "PSY 101": rec(hwDue=1)})), "school.homework",
     {"code": "PSY 101"}, T(1, 2, 1, 15.0), paths={S + "rec.PSY 101.hwDone": 1, S + "rec.ACT 221.hwDue": 1})

# ---- exams ----
w3 = T(1, 3, 2, 11.0)
case("exam: quiz 1 is in week 3", world(school()), "school.exam", {"code": "ACT 221", "exam": "q3"}, T(1, 2, 2, 11.0),
     ok=False, error="Quiz 1 is in week 3")
case("exam: open quiz 1", world(school()), "school.exam", {"code": "ACT 221", "exam": "q3"}, w3,
     paths={S + "open.code": "ACT 221", S + "open.exam": "q3", S + "open.at": w3, S + "open.sem": 1})
case("exam: hand in without opening", world(school()), "school.exam", {"code": "ACT 221", "exam": "q3", "answers": [0, 0, 0, 0, 0]},
     w3, ok=False, error="open the exam first")
SECRET = "case-secret"
key = json.loads(subprocess.check_output(["node", "--input-type=module", "-e", """
import {makeExam} from './relay/src/rules/school.js';
import {readFileSync} from 'node:fs';
const ex = {bank: JSON.parse(readFileSync('data/exams/bank.json')), courses: JSON.parse(readFileSync('data/exams/courses.json'))};
const pub = makeExam(ex, 'ACT 221', 'q3', 1), sal = makeExam(ex, 'ACT 221', 'q3', 1, '%s');
console.log(JSON.stringify({q3: pub.key, mid: makeExam(ex, 'PSY 101', 'mid', 1).key, fin: makeExam(ex, 'CIS 524', 'fin', 1).key,
  paper: {title: pub.title, q: pub.q}, q3s: sal.key, paper_s: {title: sal.title, q: sal.q}}));
""" % SECRET], cwd=ROOT))
opened = lambda code, exam, at: {"code": code, "exam": exam, "sem": 1, "at": at}
case("exam: all right", world(school(open=opened("ACT 221", "q3", w3 - 120))), "school.exam",
     {"code": "ACT 221", "exam": "q3", "answers": key["q3"]}, w3, paths={S + "rec.ACT 221.ex.q3": 100, S + "open": {}})
wrong = [(k + 1) % 4 for k in key["q3"]]
case("exam: all wrong", world(school(open=opened("ACT 221", "q3", w3 - 120))), "school.exam",
     {"code": "ACT 221", "exam": "q3", "answers": wrong}, w3, paths={S + "rec.ACT 221.ex.q3": 0})
three = key["q3"][:3] + wrong[3:]
case("exam: 3 of 5", world(school(open=opened("ACT 221", "q3", w3 - 120))), "school.exam",
     {"code": "ACT 221", "exam": "q3", "answers": three}, w3, paths={S + "rec.ACT 221.ex.q3": 60})
case("exam: time was up (quiz: 10 min)", world(school(open=opened("ACT 221", "q3", w3 - 700))), "school.exam",
     {"code": "ACT 221", "exam": "q3", "answers": key["q3"]}, w3, paths={S + "rec.ACT 221.ex.q3": 0, S + "open": {}})
case("exam: taken once", world(school(recs={"ACT 221": rec(ex={"q3": 80}), "PSY 101": rec()})), "school.exam",
     {"code": "ACT 221", "exam": "q3"}, w3, ok=False, error="already taken")
case("exam: answers must be a list", world(school(open=opened("ACT 221", "q3", w3 - 1))), "school.exam",
     {"code": "ACT 221", "exam": "q3", "answers": "abc"}, w3, ok=False, error="bad answers")
w8 = T(1, 8, 4, 10.0)
pmid = key["mid"][:9] + [(key["mid"][9] + 1) % 4]
case("exam: midterm in week 8, 9 of 10", world(school(open=opened("PSY 101", "mid", w8 - 600))), "school.exam",
     {"code": "PSY 101", "exam": "mid", "answers": pmid}, w8, paths={S + "rec.PSY 101.ex.mid": 90})
w15 = T(1, 15, 1, 20.0)
case("exam: final in week 15 (master's)", world(school(level="masters", items=[CIS], open=opened("CIS 524", "fin", w15 - 1500))),
     "school.exam", {"code": "CIS 524", "exam": "fin", "answers": key["fin"]}, w15, paths={S + "rec.CIS 524.ex.fin": 100})
# Review 4 Dec 2026, finding 7: school.paper gives the paper without the key; online the relay mixes its secret
# (EXAM_SECRET, here the case's data.exam_secret) into the seed and scores with the seed the exam was opened with.
assert key["q3s"] != key["q3"] and key["paper_s"] != key["paper"]
case("exam paper: opens the exam and gives the paper without the key", world(school()), "school.paper",
     {"code": "ACT 221", "exam": "q3"}, w3,
     paths={S + "open.code": "ACT 221", S + "open.exam": "q3", S + "open.at": w3, S + "open.sem": 1, S + "open.salted": 1,
            S + "open.paper": key["paper"], S + "open.key": None, S + "open.paper.key": None})
sec = {"exam_secret": SECRET}
c0 = len(cases)
case("exam paper with the relay's secret: a different paper", world(school()), "school.paper",
     {"code": "ACT 221", "exam": "q3"}, w3, paths={S + "open.paper": key["paper_s"], S + "open.salted": 1})
case("exam paper with the secret: the secret's key scores 100%", world(school(open=dict(opened("ACT 221", "q3", w3 - 120), salted=1))),
     "school.exam", {"code": "ACT 221", "exam": "q3", "answers": key["q3s"]}, w3, paths={S + "rec.ACT 221.ex.q3": 100, S + "open": {}})
pub_pct = round(100 * sum(1 for a, b in zip(key["q3"], key["q3s"]) if a == b) / len(key["q3"]))
case("exam paper with the secret: the public key does not score 100%", world(school(open=dict(opened("ACT 221", "q3", w3 - 120), salted=1))),
     "school.exam", {"code": "ACT 221", "exam": "q3", "answers": key["q3"]}, w3, paths={S + "rec.ACT 221.ex.q3": pub_pct})
assert pub_pct < 100
case("exam: an exam opened the old way (previous release) is scored with the public paper", world(school(open=opened("ACT 221", "q3", w3 - 120))),
     "school.exam", {"code": "ACT 221", "exam": "q3", "answers": key["q3"]}, w3, paths={S + "rec.ACT 221.ex.q3": 100})
for c in cases[c0:]:
    c["data"] = sec
case("exam paper without a secret (offline, local relay) is the public paper", world(school(open=dict(opened("ACT 221", "q3", w3 - 120), salted=1))),
     "school.exam", {"code": "ACT 221", "exam": "q3", "answers": key["q3"]}, w3, paths={S + "rec.ACT 221.ex.q3": 100})
case("exam paper: asking again keeps the start time (the time limit runs on)", world(school(open=dict(opened("ACT 221", "q3", w3 - 300), salted=1))),
     "school.paper", {"code": "ACT 221", "exam": "q3"}, w3, paths={S + "open.at": w3 - 300, S + "open.paper": key["paper"]})
case("exam paper: an exam opened the old way keeps its start time", world(school(open=opened("ACT 221", "q3", w3 - 300))),
     "school.paper", {"code": "ACT 221", "exam": "q3"}, w3, paths={S + "open.at": w3 - 300, S + "open.salted": 1})
case("exam paper: quiz 1 is in week 3", world(school()), "school.paper", {"code": "ACT 221", "exam": "q3"}, T(1, 2, 2, 11.0),
     ok=False, error="Quiz 1 is in week 3")
case("exam paper: taken once", world(school(recs={"ACT 221": rec(ex={"q3": 80}), "PSY 101": rec()})), "school.paper",
     {"code": "ACT 221", "exam": "q3"}, w3, ok=False, error="already taken")
case("exam paper: dropping the course after getting the paper leaves a W",
     world(school(open=dict(opened("ACT 221", "q3", w3 - 60), salted=1, paper=key["paper"]))), "school.enroll",
     {"level": "undergrad", "subject": "ACT", "items": [{"code": "PSY 101", "sect": "2"}]}, w3,
     paths={S + "hist.0": [1, "ACT 221", 3, "W", -1, 0, 0], S + "open": {}})
case("exam: not for a research block", world(school(level="phd", items=[LAB])), "school.exam", {"code": "LAB", "exam": "q3"}, w3,
     ok=False, error="not in your timetable")
case("exam: unknown exam", world(school()), "school.exam", {"code": "ACT 221", "exam": "q4"}, w3, ok=False, error="unknown exam")

# ---- tick: end of semester ----
s2 = T(2, 1, 0, 1.0)
case("tick: mid-semester changes nothing", world(school(recs={"ACT 221": A_REC, "PSY 101": A_REC})), "school.tick", {}, T(1, 9, 0, 1.0),
     paths={S + "sem": 1, S + "credits": 0, S + "hist": []})
case("tick: two A's, 6 credits, GPA 4.0", world(school(recs={"ACT 221": A_REC, "PSY 101": A_REC})), "school.tick", {}, s2,
     paths={S + "credits": 6, S + "att_cr": 6, S + "qp10": 240, S + "hist.0": [1, "ACT 221", 3, "A", 40, 100, 1],
            S + "standing": "good", S + "sem": 0, S + "items": [], S + "last.term_cr": 6})
case("tick: D passes for undergraduates, GPA 1.0 is academic notice", world(school(items=[ACT], recs={"ACT 221": D_REC})),
     "school.tick", {}, s2, paths={S + "hist.0": [1, "ACT 221", 3, "D", 10, 67, 1], S + "credits": 3, S + "standing": "probation"})
case("tick: F earns nothing", world(school(items=[ACT], recs={"ACT 221": F_REC})), "school.tick", {}, s2,
     paths={S + "hist.0": [1, "ACT 221", 3, "F", 0, 10, 0], S + "credits": 0, S + "att_cr": 3, S + "standing": "probation"})
case("tick: missing work counts zero at the end", world(school(items=[ACT], recs={"ACT 221": rec(on=30, hwDone=29, hwDue=1)})),
     "school.tick", {}, s2, paths={S + "hist.0.3": "F", S + "hist.0.5": 25})
case("tick: on notice again with a term below 2.0: suspended for two semesters",
     world(school(items=[ACT], recs={"ACT 221": F_REC}, standing="probation", att_cr=3, qp10=30)), "school.tick", {}, s2,
     paths={S + "standing": "suspended", S + "susp_until": 4, S + "att_cr": 6, S + "qp10": 30})
case("tick: back in good standing", world(school(items=[ACT], recs={"ACT 221": A_REC}, standing="probation", att_cr=3, qp10=30)),
     "school.tick", {}, s2, paths={S + "standing": "good", S + "qp10": 150})
case("enroll: suspended", world(school(sem=0, items=[], recs={}, standing="suspended", susp_until=4, att_cr=6, qp10=30)),
     "school.enroll", enr, T(3, 1, 0, 8.0), ok=False, error="suspended until semester 4")
case("tick: suspension over", world(school(sem=0, items=[], recs={}, standing="suspended", susp_until=4, att_cr=6, qp10=30)),
     "school.tick", {}, T(4, 1, 0, 1.0), paths={S + "standing": "probation"})
case("tick: master's C (74 %) earns credit", world(school(level="masters", items=[CIS], recs={"CIS 524": C_REC})), "school.tick", {}, s2,
     paths={S + "hist.0": [1, "CIS 524", 3, "C", 20, 74, 1], S + "credits": 3, S + "standing": "probation"})
case("tick: master's 62.5 % is an F (no D for graduate courses)", world(school(level="masters", items=[CIS], recs={"CIS 524": G_F_REC})),
     "school.tick", {}, s2, paths={S + "hist.0.3": "F", S + "hist.0.5": 63, S + "credits": 0})
case("tick: master's B- (80 %)", world(school(level="masters", items=[CIS],
     recs={"CIS 524": rec(on=30, hwDone=30, ex={"q3": 80, "q6": 80, "mid": 80, "q10": 80, "q13": 80, "fin": 70})})), "school.tick", {}, s2,
     paths={S + "hist.0.3": "B-", S + "hist.0.5": 82})
case("tick: research block attended: 9 PhD credits", world(school(level="phd", items=[LAB], recs={"LAB": rec(on=40, miss=10)})),
     "school.tick", {}, s2, paths={S + "hist.0": [1, "LAB", 9, "S", -1, 0, 1], S + "credits": 9, S + "att_cr": 0})
case("tick: research block mostly missed", world(school(level="phd", items=[LAB], recs={"LAB": rec(on=5, miss=10)})),
     "school.tick", {}, s2, paths={S + "hist.0.3": "U", S + "credits": 0})
case("tick: last credits: degree conferred, record reset",
     world(school(items=[ACT], recs={"ACT 221": A_REC}, credits=117, att_cr=117, qp10=117 * 35, walked=1)), "school.tick", {}, s2,
     paths={S + "degrees.0.level": "undergrad", S + "degrees.0.credits": 120, S + "degrees.0.gpa100": 351, S + "degrees.0.walked": 1,
            S + "credits": 0, S + "level": "", S + "need": 0})
case("tick: 120 credits but GPA below 2.0: no degree yet", world(school(items=[ACT], recs={"ACT 221": D_REC}, credits=117, att_cr=117, qp10=117 * 19)),
     "school.tick", {}, s2, paths={S + "degrees": [], S + "credits": 120, S + "standing": "probation"})
case("enroll: a second bachelor's is refused", world(school(level="", sem=0, items=[], recs={}, degrees=[{"level": "undergrad", "subject": "ACT", "sem": 1, "gpa100": 352, "credits": 120, "walked": 1}])),
     "school.enroll", enr, T(2, 1, 0, 8.0), ok=False, error="you already have this degree")

# ---- graduate (walk at commencement) ----
cer = T(1, 15, 5, 13.0)
case("graduate: 114 earned + 6 this semester = 120: walks", world(school(credits=114, att_cr=114, qp10=114 * 30)), "school.graduate", {}, cer,
     paths={S + "walked": 1})
case("graduate: not enough credits", world(school(credits=100, att_cr=100, qp10=3000)), "school.graduate", {}, cer, ok=False,
     error="not enough credits (106 of 120)")
case("graduate: GPA below 2.0", world(school(credits=114, att_cr=114, qp10=114 * 15)), "school.graduate", {}, cer, ok=False,
     error="GPA below 2.0")
case("graduate: only at commencement", world(school(credits=114, att_cr=114, qp10=114 * 30)), "school.graduate", {}, T(1, 15, 5, 11.0),
     ok=False, error="commencement is on Saturday of week 15, 12:30 to 4 pm")
case("graduate: once", world(school(credits=114, att_cr=114, qp10=114 * 30, walked=1)), "school.graduate", {}, cer, ok=False,
     error="you already walked")
case("graduate: PhD research counts as in progress", world(school(level="phd", items=[LAB], recs={"LAB": rec()}, credits=81, att_cr=30, qp10=1050)),
     "school.graduate", {}, cer, paths={S + "walked": 1})
case("graduate: not in a program", world(), "school.graduate", {}, cer, ok=False, error="not in a degree program")

# ---- CSU financial aid (owner's game rule, 4 Dec 2026): data.college.aid_cents_month each college month while
# enrolled this semester in good standing. The amount is laid over the real college data, so these cases do not move
# when data/college.json's aid changes. ----
COLLEGE = json.load(open(os.path.join(ROOT, "data/college.json")))


def aid_case(name, w, action, params, now, ok=True, error=None, paths=None, cents=40000):
    case(name, w, action, params, now, ok, error, paths)
    cases[-1]["data"] = {"college": dict(COLLEGE, aid_cents_month=cents)}


aid_case("aid: enrolling pays this month's aid", world(), "school.enroll", enr, mon8, paths={
    "players.p1.money": 240000, S + "aid_m": 100, "players.p1.ledger.0.1": 40000, "players.p1.ledger.0.2": "CSU financial aid"})
aid_case("aid: enrolling in week 6 pays month 2 only", world(), "school.enroll", enr, T(1, 6, 0, 8.0), paths={
    "players.p1.money": 240000, S + "aid_m": 101})
aid_case("aid: not when the setting is 0", world(), "school.enroll", enr, mon8, cents=0, paths={
    "players.p1.money": 200000, S + "aid_m": 0})
aid_case("aid: tick in the same month pays nothing more", world(school(aid_m=100)), "school.tick", {}, T(1, 4, 6, 20.0), paths={
    "players.p1.money": 200000, S + "aid_m": 100})
aid_case("aid: tick in week 5 pays month 2", world(school(aid_m=100)), "school.tick", {}, T(1, 5, 0, 0.5), paths={
    "players.p1.money": 240000, S + "aid_m": 101})
aid_case("aid: a late tick pays the months it missed (weeks 5-8, 9-12, 13-15)", world(school(aid_m=100)), "school.tick", {}, T(1, 14, 2, 9.0), paths={
    "players.p1.money": 320000, S + "aid_m": 103, "players.p1.ledger.2.2": "CSU financial aid"})
aid_case("aid: a record from before aid gets this month only", world(school()), "school.tick", {}, T(1, 10, 0, 9.0), paths={
    "players.p1.money": 240000, S + "aid_m": 102})
aid_case("aid: none on academic notice (probation)", world(school(standing="probation", att_cr=12, qp10=180)), "school.tick", {}, T(1, 5, 0, 9.0), paths={
    "players.p1.money": 200000, S + "aid_m": 0})
aid_case("aid: none when not enrolled this semester", world(school(sem=1, aid_m=103)), "school.tick", {}, T(2, 2, 0, 9.0), paths={
    "players.p1.money": 200000, S + "aid_m": 103})
aid_case("aid: none without classes", world(school(items=[], recs={})), "school.tick", {}, T(1, 5, 0, 9.0), paths={
    "players.p1.money": 200000})
aid_case("aid: re-enrolling the same month pays nothing more", world(school(aid_m=100)), "school.enroll", enr, T(1, 2, 0, 8.0), paths={
    "players.p1.money": 200000, S + "aid_m": 100})
aid_case("aid: a new semester's enrolment pays its first month", world(school(sem=1, aid_m=103, items=[ACT], recs={"ACT 221": A_REC})), "school.enroll",
         dict(enr, items=[{"code": "PSY 101", "sect": "2"}]), T(2, 1, 0, 8.0), paths={
    "players.p1.money": 240000, S + "aid_m": 200, S + "credits": 3})
aid_case("aid: another amount ($1,186.25), week 9 = month 3", world(school()), "school.tick", {}, T(1, 9, 0, 9.0), cents=118625, paths={
    "players.p1.money": 318625, S + "aid_m": 102})

# ---- misc ----
case("no such player", {"players": {}, "units": {}, "groups": {}}, "school.tick", {}, s2, ok=False, error="no such player")
case("unknown action", world(), "school.cheat", {}, s2, ok=False, error="unknown action")
case("tick: empty record is fine", world(), "school.tick", {}, s2, paths={S + "credits": 0, S + "standing": "good"})

out = os.path.join(ROOT, "tests/econ/school_cases.json")
with open(out, "w") as f:
    f.write("[\n" + ",\n".join(json.dumps(c, separators=(",", ":")) for c in cases) + "\n]\n")
print(f"{len(cases)} cases -> {out}")
