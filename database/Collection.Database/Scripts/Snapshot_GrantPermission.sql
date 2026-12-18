-- Run once per environment AFTER the Snapshot tables are published.
-- Gives the "Snapshot.View" permission (key 81, see StaticDataService) to Administrator (1) and System Admin (6).
-- You can also tick it in the User module instead; this is only a shortcut.
INSERT INTO dbo.tblPermission (flngPermissionKey, flngRoleKey)
SELECT v.p, v.r
FROM (VALUES (81, 1), (81, 6)) AS v(p, r)
WHERE NOT EXISTS (SELECT 1 FROM dbo.tblPermission x WHERE x.flngPermissionKey = v.p AND x.flngRoleKey = v.r);
GO

-- Staging refresh: after copying production over staging, remove the production recordings:
-- DELETE FROM dbo.tblSnapshotChunk; DELETE FROM dbo.tblSnapshotMarker; DELETE FROM dbo.tblSnapshotSession;
