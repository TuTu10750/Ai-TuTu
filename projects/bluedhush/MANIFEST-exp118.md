# EXP118 (076ALBUMCITY118)
- Online sort root cause: setListArray/setGridArray never called (log d14774b0); sort manager listDataSources/gridDataSources in place post-parse + inputWithArray arg.
- Startup: chain delay 0.08->0.22, BH77FixVisitor scan throttle 0.6s.
- Visit refresh: v117 visibility gate never fired; force refreshVisit willAppear+1s (8s throttle).
- Result pin avatar (UI only, BHVLocPanel pin segment + homeBtnTapped capture).
- delivery_check 118 PASS.
