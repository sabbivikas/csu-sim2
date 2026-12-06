// Only names and aggregate scores leave D1. Semester GPA is credit weighted.
export async function leaderboard(db, sem) {
  const visible = "COALESCE(json_extract(p.extra,'$.social.hidden'),0)=0";
  const [earned, grades] = await db.batch([
    db.prepare(
      `SELECT name, json_extract(jobs,'$.earned') AS score FROM players p WHERE ${visible} AND score>0 ORDER BY score DESC,p.pid LIMIT 10`,
    ),
    db
      .prepare(
        `SELECT name, ROUND(SUM((h.value ->> 2) * (h.value ->> 4))*0.1/SUM(h.value ->> 2),2) AS score FROM players p,
      json_each(p.school,'$.hist') h WHERE ${visible} AND (h.value ->> 0)=? AND (h.value ->> 4)>=0
      GROUP BY p.pid ORDER BY score DESC,p.pid LIMIT 10`,
      )
      .bind(sem),
  ]);
  return { sem, earned: earned.results, grades: grades.results };
}
