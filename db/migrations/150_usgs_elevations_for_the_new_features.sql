-- Elevations for the eight waterfalls 143 created.
--
-- 097 queried the USGS Elevation Point Query Service for every feature we
-- held a coordinate for, and 106 accepted those readings where nothing
-- competed. Both ran before 143 split the hikingwnc range pages into eight
-- features of their own, so those eight were never asked about. Three of them
-- had no elevation at all, which is 3 of the 57 waterfalls missing one.
--
-- The other 54 are not a USGS problem. They have no coordinate, and the
-- service answers about a point; see the note at the end.
--
-- Written by hand rather than by rerunning the importer, which regenerates
-- 097 wholesale from the whole cache -- 921 rows into a migration that has
-- already run.
--
-- Five of the eight already carried an elevation from hikingwnc's own table,
-- so for them this is a second reading rather than a first, and the two agree
-- closely:
--
--   1306  Upper Big Cliff Falls   hikingwnc 2297   usgs 2232   2.9% apart
--   1307  Split Falls             hikingwnc 2198   usgs 2160   1.8%
--   1308  Black Eft Falls         hikingwnc 3215   usgs 3198   0.5%
--   1309  D Eft Falls             hikingwnc 3347   usgs 3357   0.3%
--   1310  Hidden Cl Eft Falls     hikingwnc 3445   usgs 3443   0.1%
--
-- That is worth more than the numbers themselves. Those five coordinates come
-- from one source and nothing corroborates them, so a USGS ground elevation
-- agreeing with hikingwnc's stated elevation to within 3% is evidence that
-- the coordinate is somewhere near right -- the test 106 used to catch Big
-- Bearwallow Falls and Cutler Falls, which disagreed by more than 15% and
-- turned out to be coordinate problems rather than elevation ones.
--
-- As in 097, the reading is the ground elevation at OUR point, so it inherits
-- whatever error that point has. It is a statement about the coordinate, not a
-- survey of the waterfall.

BEGIN;

INSERT INTO claim_groups (ref, feature_id, source, url, identity_certain, note) VALUES
('usgs|1303|epqs', 1303, 'usgs', 'https://epqs.nationalmap.gov/v1/json', true,
 'Ground elevation at 34.82280, -83.25157, the coordinate we hold for this feature. Queried once and cached; see data/spider-cache/usgs-epqs/1303.json.'),
('usgs|1304|epqs', 1304, 'usgs', 'https://epqs.nationalmap.gov/v1/json', true,
 'Ground elevation at 34.81889, -83.26679, the coordinate we hold for this feature. Queried once and cached; see data/spider-cache/usgs-epqs/1304.json.'),
('usgs|1305|epqs', 1305, 'usgs', 'https://epqs.nationalmap.gov/v1/json', true,
 'Ground elevation at 34.81947, -83.26818, the coordinate we hold for this feature. Queried once and cached; see data/spider-cache/usgs-epqs/1305.json.'),
('usgs|1306|epqs', 1306, 'usgs', 'https://epqs.nationalmap.gov/v1/json', true,
 'Ground elevation at 35.05473, -82.84459, the coordinate we hold for this feature. Queried once and cached; see data/spider-cache/usgs-epqs/1306.json.'),
('usgs|1307|epqs', 1307, 'usgs', 'https://epqs.nationalmap.gov/v1/json', true,
 'Ground elevation at 35.05418, -82.84523, the coordinate we hold for this feature. Queried once and cached; see data/spider-cache/usgs-epqs/1307.json.'),
('usgs|1308|epqs', 1308, 'usgs', 'https://epqs.nationalmap.gov/v1/json', true,
 'Ground elevation at 35.19629, -82.95697, the coordinate we hold for this feature. Queried once and cached; see data/spider-cache/usgs-epqs/1308.json.'),
('usgs|1309|epqs', 1309, 'usgs', 'https://epqs.nationalmap.gov/v1/json', true,
 'Ground elevation at 35.19718, -82.95831, the coordinate we hold for this feature. Queried once and cached; see data/spider-cache/usgs-epqs/1309.json.'),
('usgs|1310|epqs', 1310, 'usgs', 'https://epqs.nationalmap.gov/v1/json', true,
 'Ground elevation at 35.19748, -82.95943, the coordinate we hold for this feature. Queried once and cached; see data/spider-cache/usgs-epqs/1310.json.')
ON CONFLICT (ref) DO NOTHING;

INSERT INTO claims (group_id, feature_id, field, value, accepted)
SELECT g.id, g.feature_id, 'elevation_ft', v.feet::jsonb, false
FROM (VALUES
  ('usgs|1303|epqs', '1515'),
  ('usgs|1304|epqs', '1327'),
  ('usgs|1305|epqs', '1301'),
  ('usgs|1306|epqs', '2232'),
  ('usgs|1307|epqs', '2160'),
  ('usgs|1308|epqs', '3198'),
  ('usgs|1309|epqs', '3357'),
  ('usgs|1310|epqs', '3443')
) AS v(ref, feet)
JOIN claim_groups g ON g.ref = v.ref
WHERE NOT EXISTS (SELECT 1 FROM claims c
                  WHERE c.group_id = g.id AND c.field = 'elevation_ft');

-- 106's rule, applied to these eight: accept the USGS reading only where
-- nothing is already accepted. For the three Fall Creek falls it is the only
-- reading anyone has; for the other five, hikingwnc's accepted value stands
-- and the unique index on one accepted claim per field would refuse a second
-- in any case.
UPDATE claims c
SET accepted = true
FROM claim_groups cg
WHERE c.group_id = cg.id
  AND cg.source = 'usgs'
  AND c.field = 'elevation_ft'
  AND c.feature_id BETWEEN 1303 AND 1310
  AND NOT EXISTS (
    SELECT 1 FROM claims other
    WHERE other.feature_id = c.feature_id
      AND other.field = 'elevation_ft'
      AND other.accepted
  );

UPDATE features f
SET elevation_ft = (c.value #>> '{}')::integer
FROM claims c
WHERE c.feature_id = f.id
  AND c.field = 'elevation_ft'
  AND c.accepted
  AND f.id BETWEEN 1303 AND 1310
  AND f.elevation_ft IS DISTINCT FROM (c.value #>> '{}')::integer;

-- The remaining 54 waterfalls with no elevation have no coordinate either, so
-- there is no point to ask USGS about. Two of them do hold a coordinate claim
-- from a source we are certain about, unaccepted, which is why the feature has
-- no position at all and drops out of every geographic filter and off the map:
--
--   570  Lower Catawba Falls  dwhike       35.604374, -82.244917
--   910  Lanier Falls         ncwaterfalls 35.478971, -78.930546
--
-- Accepting those is arbitration and belongs in its own migration with a
-- person's decision behind it. The other 52 have no coordinate from anybody.

INSERT INTO schema_migrations (filename) VALUES ('150_usgs_elevations_for_the_new_features.sql')
ON CONFLICT (filename) DO NOTHING;

COMMIT;
