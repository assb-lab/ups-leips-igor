#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3
#pragma rtFunctionErrors = 1

// Include after Macro_VersaProbe.ipf in a disposable experiment. No real data needed.
Function VPT_Assert(variable condition, string message)

	if(!condition)
		Abort "VPT FAIL: " + message
	endif
End

// Control upper must end above control lower on the analysis panel.
Function VPT_AssertBelow(string upper, string lower, string message)

	ControlInfo/W=VPT_AnalysisPanel $upper
	variable bottom = V_top + V_Height
	ControlInfo/W=VPT_AnalysisPanel $lower
	VPT_Assert(bottom <= V_top, message)
End

Function VPT_Core()

	DFREF previous = GetDataFolderDFR()
	SetDataFolder root:
	string folderName = UniqueName("VPT_CoreData", 11, 0)
	NewDataFolder/S $folderName
	variable failed = 0
	try
		VPT_CoreBody(); AbortOnRTE
	catch
		failed = 1
		variable error = GetRTError(1)
	endtry
	SetDataFolder previous
	KillDataFolder $("root:" + folderName)
	if(failed)
		Abort "VPT core regressions failed; synthetic data were removed."
	endif
	Print "VPT PASS: core synthetic regressions"
	return 0
End

Function VPT_CoreBody()

	Make/FREE/T/N=8 rows = {"header1", "header2", "Region", "header4", "header5", "0 , 0", "1,2", "2 , 4"}
	Make/FREE/D/N=0 xx, yy, starts, counts
	Make/FREE/T/N=0 regions
	VPT_Assert(VP_ParseBlocks(rows, xx, yy, regions, starts, counts) == 0, "EOF block with optional comma spacing")

	VPT_Assert(numpnts(xx) == 3 && xx[0] == 0 && yy[0] == 0, "valid zero pair")
	VPT_Assert(cmpstr(regions[0], "Region") == 0, "third header row is region")
	Make/FREE/T/N=7 missingHeader = {"header1", "header2", "Region", "header4", "0,0", "1,2", "2,4"}
	VPT_Assert(VP_ParseBlocks(missingHeader, xx, yy, regions, starts, counts) < 0, "four headers must not silently consume first numeric point")
	Make/FREE/T/N=7 numericMetadata = {"header1", "1486.6", "Region", "Pass energy,20", "header5", "0,0", "1,2"}
	VPT_Assert(VP_ParseBlocks(numericMetadata, xx, yy, regions, starts, counts) == 0 && numpnts(xx) == 2, "five headers permit numeric scalar and labelled metadata")
	// Invented values only: the fourth MultiPak header can itself be a numeric pair.
	Make/FREE/T/N=8 pairedMetadata = {"1", "Synthetic instrument", "SyntheticRegion", "3,0.5", "Scale,2", "0,0", "1,2", "2,4"}
	VPT_Assert(VP_ParseBlocks(pairedMetadata, xx, yy, regions, starts, counts) == 0, "fourth header permits numeric acquisition metadata")
	VPT_Assert(numpnts(xx) == 3 && xx[0] == 0 && yy[0] == 0 && xx[2] == 2 && yy[2] == 4, "metadata excluded and every measurement retained")
	VPT_Assert(starts[0] == 0 && counts[0] == 3, "paired metadata leaves correct spectrum boundaries")
	Make/FREE/T/N=17 pairedMultiple = {"1", "Synthetic instrument", "SyntheticOne", "3,0.5", "Scale,2", "0,0", "1,2", "2,4", "", "1", "Synthetic instrument", "SyntheticTwo", "4,0.25", "Scale,2", "3,6", "4,8", "5,10"}
	VPT_Assert(VP_ParseBlocks(pairedMultiple, xx, yy, regions, starts, counts) == 0 && numpnts(regions) == 2, "numeric acquisition metadata accepted in subsequent blocks")
	VPT_Assert(starts[1] == 3 && counts[1] == 3 && xx[3] == 3 && yy[5] == 10, "later metadata excluded using block-relative header position")
	Make/FREE/T/N=7 missingFinalHeader = {"1", "Synthetic instrument", "SyntheticRegion", "3,0.5", "0,0", "1,2", "2,4"}
	VPT_Assert(VP_ParseBlocks(missingFinalHeader, xx, yy, regions, starts, counts) < 0, "numeric acquisition metadata does not hide a missing fifth header")
	Make/FREE/T/N=16 multiple = {"h1", "h2", "first", "h4", "h5", "0,0", "1,2", "", "h1", "h2", "second", "h4", "h5", "2,3", "3,4", ""}
	VPT_Assert(VP_ParseBlocks(multiple, xx, yy, regions, starts, counts) == 0 && numpnts(regions) == 2, "multiple blocks and trailing blank")
	VPT_Assert(starts[1] == 2 && counts[1] == 2, "region point boundaries")
	rows[7] = "bad,4"
	VPT_Assert(VP_ParseBlocks(rows, xx, yy, regions, starts, counts) < 0, "malformed pair rejected")
	Make/D/O/N=1 sentinel = {123}
	VPT_Assert(VP_ImportBlocks(rows, "sentinel", 0, 0) < 0 && sentinel[0] == 123, "invalid import preserves old waves")
	rows[7] = "NaN,4"
	VPT_Assert(VP_ParseBlocks(rows, xx, yy, regions, starts, counts) < 0, "nonfinite pair rejected")
	Redimension/N=6 rows
	rows[5] = "0,0"
	VPT_Assert(VP_ParseBlocks(rows, xx, yy, regions, starts, counts) < 0, "too short spectrum rejected")
	Make/FREE/D/N=2 edge = {2, 2}, bg = {0, 0}
	VPT_Assert(VP_Intersection(edge, bg) == -1, "finite intersection")
	bg[1] = 2
	VPT_Assert(numtype(VP_Intersection(edge, bg)) == 2, "parallel intersection rejected")
	bg[1] = 2 + 1e-14
	VPT_Assert(numtype(VP_Intersection(edge, bg)) == 2, "near parallel intersection rejected")
	Make/FREE/D/N=4 derivative = {1, 5, 3, 0}, intensity = {20, 10, 0, 0}
	VPT_Assert(VP_PeakIndex(derivative) == 1, "derivative uses own maximum")
	VPT_Assert(VP_ClampPoint(-6, 4) == 0 && VP_ClampPoint(8, 4) == 3, "cursor bounds")
	Make/FREE/T/N=11 casa = {"h", "h", "h", "h", "h", "h", "h", "\" B.E. \",CPS,CPS", "0,1,2", "1,2,3", "2,3,4"}
	string names1 = ""
	string names2 = ""
	VPT_Assert(VP_ImportCasa(casa, "casa", names1) == 0, "Casa import")
	VPT_Assert(VP_ImportCasa(casa, "casa", names2) == 0, "Casa reimport")
	VPT_Assert(cmpstr(StringFromList(0, names1), StringFromList(0, names2)) != 0, "Casa unique X")
	VPT_Assert(cmpstr(StringFromList(1, names1), StringFromList(2, names1)) != 0, "Casa duplicate header uniqueness")
	WAVE casaY = $StringFromList(2, names1)
	VPT_Assert(casaY[0] == 2, "Casa correct column references")
	Make/FREE/T/N=22 twoCasa
	twoCasa = casa[mod(p, 11)]
	Make/FREE/D/N=3 casaBounds = {0, 11, 22}
	VPT_Assert(VP_ValidateCasaRegions(twoCasa, casaBounds) == 0, "all Casa regions preflight")
	twoCasa[18] = "energy,CPS,CPS"
	VPT_Assert(VP_ValidateCasaRegions(twoCasa, casaBounds) < 0 && casaY[0] == 2, "invalid later Casa region preserves existing data")
	casa[7] = "energy,CPS,CPS"
	VPT_Assert(VP_ImportCasa(casa, "invalid", names2) < 0, "Casa missing B.E. rejected")
	// Preserve a preexisting legacy generic fit while storing both new fit kinds.
	Make/D/O/N=2 coef_edge = {77, 88}, source = {0, 1}
	VPT_Assert(!VP_CoefMatches(coef_edge, source, 1) && coef_edge[0] == 77, "legacy generic unmodified and insufficient provenance")
	VP_StoreLine(source, edge, 1)
	VP_StoreLine(source, bg, 3)
	WAVE vbm    = coef_edge_VBM
	WAVE cutoff = coef_edge_Ecut
	VPT_Assert(vbm[0] == 2 && cutoff[0] == 0, "independent fit kinds regardless of order")
	VPT_Assert(VP_CoefMatches(vbm, source, 1), "fit source and kind provenance")
	Make/D/O/N=2 other = {0, 1}
	VPT_Assert(!VP_CoefMatches(vbm, other, 1), "reject other source")
	VPT_LinearExtrapolation()
	Make/FREE/D/N=2 segment
	VPT_Assert(VP_ClipLine(100, -10, 39, 0, -5, 105, segment) == 0 && abs(segment[0]) < 1e-12 && abs(segment[1] - 10.5) < 1e-12, "steep line clipped on a reversed axis")
	VPT_Assert(VP_ClipLine(1, 0, 0, 10, 0, 2, segment) == 0 && segment[0] == 0 && segment[1] == 10, "flat visible line spans the axis")
	VPT_Assert(VP_ClipLine(500, 1, 0, 10, 0, 2, segment) < 0 && segment[0] == 0 && segment[1] == 10, "line outside the box reported")
	Make/FREE/D/N=5 efCoef = {1, 0, 10, 5, 0}
	VPT_Assert(numtype(EFStep_KE(efCoef, 5)) == 0 && numtype(EFStep_BE(efCoef, 5)) == 0, "EF step functions stay finite when sigma is zero")
	string fn1 = "Mac:dir:1-sample+5V.csv"
	format_filename_VP(fn1)
	VPT_Assert(cmpstr(fn1, "a1sample_5V") == 0, "filename formatter cleans illegal name characters")
	string fn2 = "Mac:dir:plainname"
	format_filename_VP(fn2)
	VPT_Assert(cmpstr(fn2, "plainname") == 0, "filename formatter handles names without a period")
	Make/FREE/T/N=0 splitOut
	str_to_textwave("a\rb\rc\rd\re\rf\rg\rh\ri\rj\r", splitOut, "\r")
	str_to_textwave("k\rl", splitOut, "\r")
	VPT_Assert(numpnts(splitOut) == 12 && cmpstr(splitOut[0], "a") == 0 && cmpstr(splitOut[9], "j") == 0 && cmpstr(splitOut[11], "l") == 0, "str_to_textwave appends cleanly and keeps trailing line")
	string maxBase = "S"
	variable li
	for(li = 1; li < 255; li += 1)
		maxBase += "a"
	endfor
	string suffixed = VP_SuffixedName(maxBase, "_Ecutoff")
	VPT_Assert(strlen(suffixed) == 255 && StringMatch(suffixed, "*_Ecutoff"), "suffixed name stays within 255 bytes and keeps suffix")
	return 0
End

// The closed-form extrapolation must agree with Igor's own line fit.
Function VPT_LinearExtrapolation()

	Make/FREE/D/N=5 result
	Make/FREE/D/N=3 biasX = {-10, -7, -5}
	Make/FREE/D/N=3 exact = 5.72 + 0.02 * biasX[p]
	VPT_Assert(VP_LinearExtrapolate(exact, biasX, result) == 0, "three biases extrapolate")
	VPT_Assert(abs(result[0] - 5.72) < 1e-10 && abs(result[1] - 0.02) < 1e-10 && result[3] == 3, "exact line intercept and slope")
	VPT_Assert(result[2] < 1e-8, "exact line has no intercept uncertainty")
	Make/FREE/D/N=4 noisyX = {-10, -7, NaN, -5}
	Make/FREE/D/N=4 noisyY = {5.40, 5.47, 9.99, 5.49}
	VPT_Assert(VP_LinearExtrapolate(noisyY, noisyX, result) == 0 && result[3] == 3, "nonfinite pair excluded")
	Make/FREE/D/N=3 fitX = {-10, -7, -5}
	Make/FREE/D/N=3 fitY = {5.40, 5.47, 5.49}
	Make/FREE/D/N=2 coefficients
	CurveFit/Q/N line, kwCWave=coefficients, fitY/X=fitX
	WAVE W_sigma
	VPT_Assert(abs(result[0] - coefficients[0]) < 1e-9 && abs(result[1] - coefficients[1]) < 1e-9, "matches CurveFit line coefficients")
	VPT_Assert(abs(result[2] - W_sigma[0]) < 1e-9 && abs(result[4] - W_sigma[1]) < 1e-9, "matches CurveFit standard errors")
	KillWaves/Z W_sigma
	Make/FREE/D/N=2 twoX = {-10, -5}, twoY = {5.4, 5.5}
	VPT_Assert(VP_LinearExtrapolate(twoY, twoX, result) == 0 && abs(result[0] - 5.6) < 1e-10 && abs(result[1] - 0.02) < 1e-10, "two biases give the line through them")
	VPT_Assert(numtype(result[2]) == 2 && result[3] == 2, "two biases have no sigma")
	Make/FREE/D/N=1 oneX = {-10}, oneY = {5.5}
	VPT_Assert(VP_LinearExtrapolate(oneY, oneX, result) == 0 && result[0] == 5.5 && numtype(result[1]) == 2, "one bias gives its IP without a slope")
	Make/FREE/D/N=3 sameX = {-5, -5, -5}
	VPT_Assert(VP_LinearExtrapolate(fitY, sameX, result) == 0 && abs(result[0] - mean(fitY)) < 1e-10 && numtype(result[1]) == 2, "equal biases give their mean without a slope")
	Make/FREE/D/N=2 noneX = {NaN, -5}, noneY = {5.4, NaN}
	VPT_Assert(VP_LinearExtrapolate(noneY, noneX, result) < 0 && result[3] == 0, "no finite pair rejected")
End

// Full graph/global integration suite must run in an empty disposable experiment.
// It refuses an existing Macro_VP folder; no live experiment data are renamed.
Function VPT_Run()

	if(DataFolderExists("root:Macro_VP") || DataFolderExists("root:VPT_TestData") || WinType("VPT_AnalysisPanel") || WinType("UPS_analysis") || WinType("VP_IP_vs_bias") || WinType("VP_Ecut_vs_bias") || WinType("VP_VBM_vs_bias") || WinType("VP_bias_table"))
		Abort "VPT_Run requires a disposable empty experiment. Use VPT_Core for isolated helper checks."
	endif
	VPT_Core()
	DFREF previous = GetDataFolderDFR()
	NewDataFolder/S root:VPT_TestData
	variable failed = 0
	try
		VPT_GlobalBody(); AbortOnRTE
	catch
		failed = 1
		variable error = GetRTError(1)
	endtry
	DoWindow/K VPT_FitGraph
	DoWindow/K VPT_LongNameGraph
	DoWindow/K VPT_AnalysisPanel
	DoWindow/K VP_IP_vs_bias
	DoWindow/K VP_Ecut_vs_bias
	DoWindow/K VP_VBM_vs_bias
	DoWindow/K VP_bias_table
	SetDataFolder previous
	KillDataFolder/Z root:Macro_VP
	KillDataFolder/Z root:VPT_TestData
	if(failed)
		Abort "VPT global regressions failed; synthetic experiment data were removed."
	endif
	Print "VPT PASS: all synthetic regression assertions"
	return 0
End

Function VPT_GlobalBody()

	VPT_GraphGrid()
	// The offset initializer accepts explicit values and preserves saved global names.
	initCopyOffset_VP(2.5, 3)
	NVAR savedOffset    = root:Macro_VP:oftCP
	NVAR savedIncrement = root:Macro_VP:intCP
	VPT_Assert(savedOffset == 2.5 && savedIncrement == 3, "copy offset initializer stores explicit arguments in legacy globals")
	initCopyOffset_VP(-1.25, 7)
	VPT_Assert(savedOffset == -1.25 && savedIncrement == 7, "copy offset initializer updates existing saved globals")
	SetDataFolder root:VPT_TestData
	VPT_ImportModes()
	VP_InitAnalysis()
	NVAR value = root:Macro_VP:VBM_UPS
	value = 3.25
	SVAR sample = root:Macro_VP:UPS_analysis:sample_name
	sample = "edited sample"
	NVAR bandpass = root:Macro_VP:type_bandpass_filter
	NVAR order    = root:Macro_VP:No_of_LEIPS_wave
	bandpass = 3; order = 7
	VP_InitAnalysis()
	VPT_Assert(bandpass == 3 && order == 7, "reopen preserves custom filter and trace order")
	VPT_Assert(value == 3.25 && cmpstr(sample, "edited sample") == 0, "reopen preserves single analysis")
	VPT_Assert(!VP_IPReady(), "new session rejects uncomputed IP")
	NVAR vbmReady = root:Macro_VP:VP_VBM_valid
	NVAR cutReady = root:Macro_VP:VP_Ecut_valid
	vbmReady = 1; cutReady = 1
	VPT_Assert(VP_IPReady(), "single analysis computed globals accepted")
	KillVariables root:Macro_VP:VP_state_version, root:Macro_VP:VP_VBM_valid, root:Macro_VP:VP_Ecut_valid
	VPT_Assert(VP_IPReady(), "legacy globals accepted without new state")
	VP_InitTables()
	WAVE voltage = root:Macro_VP:UPS_analysis:Voltage_for_IP_UPS_wave
	WAVE result  = root:Macro_VP:UPS_analysis:IP_UPS_wave
	VPT_Assert(numtype(result[0]) == 2, "new result cells are NaN")
	voltage[0] = -12.345
	result[0]  = 4.321
	VP_InitTables()
	VPT_Assert(result[0] == 4.321, "edited saved result cell preserved")
	VPT_Assert(voltage[0] == -12.345, "edited independent voltage preserved")
	VPT_PanelSettings()
	VPT_FitIntegration()
	VPT_BiasWorkflow()
	VPT_LiveFit()
	VPT_UPSLEIPSGraph()
End

// Recreate the actual panel through its supported macro entry in the disposable suite.
Function VPT_PanelSettings()

	DFREF previous = GetDataFolderDFR()
	Execute "UPS_analysis_new()"
	DoWindow/C VPT_AnalysisPanel
	ControlInfo/W=VPT_AnalysisPanel t2_bandpass
	VPT_Assert(V_value == 3, "reopened panel displays the preserved bandpass filter")
	GetWindow VPT_AnalysisPanel, wsize
	VPT_Assert(V_left == (4 * 322) && V_top == 53, "panel opens right of the 4-column graph grid")
	NVAR bandpass = root:Macro_VP:type_bandpass_filter
	VPT_Assert(bandpass == 3, "opening panel preserves the computation's bandpass filter")
	PopMenuProc_bandpass_VP("t2_bandpass", 2, "2_4.43 eV")
	VPT_Assert(bandpass == 2, "bandpass menu can be changed before fitting LEET(der)")
	PopMenuProc_bandpass_VP("t2_bandpass", 3, "3_4.35 eV")
	ControlInfo/W=VPT_AnalysisPanel t0_calc
	VPT_Assert(V_disable == 0, "first tab shows the 0 V VBM controls")
	ControlInfo/W=VPT_AnalysisPanel t0_load
	VPT_Assert(strsearch(S_recreation, "ButtonProc_load_once_VP", 0) >= 0, "0 V tab loads one file per click")
	variable loadBottom = V_top + V_Height
	ControlInfo/W=VPT_AnalysisPanel t0_cursor
	variable cursorTop = V_top
	ControlInfo/W=VPT_AnalysisPanel t0_edge
	VPT_Assert(loadBottom < cursorTop && cursorTop < V_top, "Put cursors sits between Load and VBM edge in the flow")
	ControlInfo/W=VPT_AnalysisPanel t1_load
	VPT_Assert(strsearch(S_recreation, "ButtonProc_3_VP", 0) >= 0, "bias tab keeps repeated loading")
	ControlInfo/W=VPT_AnalysisPanel vp_tabs
	VPT_Assert(strsearch(S_recreation, "② IP(bias)", 0) >= 0, "second tab is labelled IP(bias)")
	ControlInfo/W=VPT_AnalysisPanel t1_calc
	VPT_Assert(V_disable == 1, "first tab hides the biased cut-off controls")
	VP_ShowPanelTab("VPT_AnalysisPanel", 1)
	ControlInfo/W=VPT_AnalysisPanel t1_calc
	VPT_Assert(V_disable == 0, "bias tab shows its controls")
	ControlInfo/W=VPT_AnalysisPanel t0_calc
	VPT_Assert(V_disable == 1, "bias tab hides the VBM controls")
	ControlInfo/W=VPT_AnalysisPanel button4
	VPT_Assert(V_disable == 0, "shared graph controls stay visible on every tab")
	ControlInfo/W=VPT_AnalysisPanel t1_biastabs
	VPT_Assert(V_disable == 0 && V_value == 0 && strsearch(S_recreation, "-10 V", 0) >= 0, "default bias sub-tabs shown with -5 V selected")
	VPT_Assert(cmpstr(GetUserData("VPT_AnalysisPanel", "t1_biastabs", "count"), "3") == 0, "three default bias sub-tabs")
	VPT_Assert(V_Width == 436 && strsearch(S_recreation, "os9", 0) >= 0, "bias sub-tabs use one full-size outline frame")
	VP_BiasRow(-3, 1)
	VP_RefreshBiasTabs("VPT_AnalysisPanel")
	ControlInfo/W=VPT_AnalysisPanel t1_biastabs
	VPT_Assert(cmpstr(GetUserData("VPT_AnalysisPanel", "t1_biastabs", "count"), "4") == 0 && V_value == 1, "added bias tab sorted before -5 V; selection kept")
	VP_RemoveBias(-3)
	VP_RefreshBiasTabs("VPT_AnalysisPanel")
	ControlInfo/W=VPT_AnalysisPanel t1_biastabs
	VPT_Assert(cmpstr(GetUserData("VPT_AnalysisPanel", "t1_biastabs", "count"), "3") == 0 && strsearch(S_recreation, "-3 V", 0) < 0, "removed bias tab disappears")
	ControlInfo/W=VPT_AnalysisPanel t1_graph
	VPT_Assert(V_flag == 3 && V_disable == 0, "spectrum graph select box shown in the bias tab")
	ControlInfo/W=VPT_AnalysisPanel vp_live
	VPT_Assert(V_flag == 2 && V_disable == 0, "live fit toggle shown below the tabs")
	ControlInfo/W=VPT_AnalysisPanel t1_live
	VPT_Assert(V_flag == 0, "no separate live fit toggle in the bias tab")
	ControlInfo/W=VPT_AnalysisPanel t0_graph
	VPT_Assert(V_flag == 3 && V_disable == 1, "VB graph select box belongs to tab ①")
	ControlInfo/W=VPT_AnalysisPanel t2_graph
	VPT_Assert(V_flag == 3, "LEIPS graph select box exists")
	ControlInfo/W=VPT_AnalysisPanel t4_graph
	VPT_Assert(V_flag == 3, "REELS graph select box exists")
	VPT_AssertBelow("t0_load", "t0_graph", "VB graph select box below Load")
	VPT_AssertBelow("t0_graph", "t0_cursor", "VB graph select box above Put cursors")
	VPT_AssertBelow("t2_convert", "t2_graph", "LEIPS graph select box below Convert")
	VPT_AssertBelow("t2_graph", "t2_cursor", "LEIPS graph select box above Put cursors")
	VPT_AssertBelow("t4_style", "t4_graph", "REELS graph select box below the E_loss axis")
	ControlInfo/W=VPT_AnalysisPanel t1_note
	VPT_Assert(V_flag == 0, "formula notes removed")
	ControlInfo/W=VPT_AnalysisPanel t1_edge
	variable vbmLeft = V_left
	ControlInfo/W=VPT_AnalysisPanel t1_cutedge
	VPT_Assert(V_left < vbmLeft, "cut-off column on the left, VBM column on the right")
	VPT_AssertBelow("t2_fit", "t2_bandpass", "LEET fit before the bandpass filter")
	VPT_AssertBelow("t2_bandpass", "t2_epeak", "bandpass filter before the values")
	VPT_AssertBelow("t2_evac", "t2_drawevac", "values before drawing E_vac")
	VPT_AssertBelow("t4_style", "t4_cursor", "REELS axis before Put cursors")
	VPT_AssertBelow("t4_cursor", "t4_edge", "REELS Put cursors before the onset edge")
	VPT_AssertBelow("t3_ea", "t3_step1", "UPS-LEIPS steps below the parameters")
	VPT_AssertBelow("t3_step1", "t3_step2", "step ① above step ②")
	VPT_AssertBelow("t3_step2", "t3_create", "step ② above the ③ button")
	ControlInfo/W=VPT_AnalysisPanel t3_create
	VPT_Assert(V_Width < 420 && strsearch(S_recreation, "③", 0) < 0, "Create button is not full width and has no step number")
	DrawAction/W=VPT_AnalysisPanel/L=ProgBack commands
	VPT_Assert(strsearch(S_recreation, "arrow", 0) >= 0 && strsearch(S_recreation, "Cursor(G, H)", 0) >= 0, "bias tab draws flow arrows and cursor labels")
	VP_ShowPanelTab("VPT_AnalysisPanel", 3)
	DrawAction/W=VPT_AnalysisPanel/L=ProgBack commands
	VPT_Assert(strsearch(S_recreation, "Cursor(G, H)", 0) < 0, "guides of a hidden tab are removed")
	VP_ShowPanelTab("VPT_AnalysisPanel", 1)
	DoWindow/K VPT_AnalysisPanel
	Execute "UPS_analysis_new()"
	DoWindow/C VPT_AnalysisPanel
	ControlInfo/W=VPT_AnalysisPanel t1_calc
	VPT_Assert(V_disable == 0, "reopened panel restores the last tab")
	VP_ShowPanelTab("VPT_AnalysisPanel", 0)
	DoWindow/K VPT_AnalysisPanel
	SetDataFolder previous
End

// Run only inside VPT_Run's disposable experiment: successful imports publish global lists.
Function VPT_ImportModes()

	Make/FREE/T/N=8 rows = {"header1", "header2", "Region", "header4", "header5", "0,0", "1,2", "2,4"}
	VPT_Assert(VP_ImportBlocks(rows, "xpsMode", -1, 0) == 0, "XPS import mode")
	VPT_Assert(VP_ImportBlocks(rows, "leetMode", 0, 0) == 0, "LEET import mode")
	VPT_Assert(VP_ImportBlocks(rows, "derivativeMode", 1, 0) == 0, "LEET derivative import mode")
	WAVE xpsX        = xpsMode_Region_BE
	WAVE leetY       = leetMode_Region_CPS
	WAVE derivativeY = derivativeMode_Region_der_CPS
	VPT_Assert(xpsX[0] == 0 && leetY[2] == 4 && derivativeY[1] == 2, "import modes preserve numeric data and derivative suffix")
End

Function VPT_FitIntegration()

	VP_InitAnalysis()
	Make/D/O/N=12 measuredX = 50 - 2 * p, measuredY = 0, extra = 100 + p, otherX = 100 - 3 * p
	measuredY[0, 2] = 2 * measuredX[p] + 2
	measuredY[6, 8] = 3 * measuredX[p] - 40
	Display/N=VPT_FitGraph extra vs measuredX
	AppendToGraph measuredY vs measuredX
	Cursor/P A, measuredY, 0
	Cursor/P B, measuredY, 2
	Cursor/P C, measuredY, 3
	Cursor/P D, measuredY, 5
	Cursor/P E, measuredY, 6
	Cursor/P F, measuredY, 8
	Cursor/P G, measuredY, 9
	Cursor/P H, measuredY, 11
	VP_PlaceCursor("A", 1, 0)
	VP_PlaceCursor("B", 1, 2)
	VPT_Assert(pcsr(A) == 0 && pcsr(B) == 2, "cursor helper places point indices on descending nonidentity X")
	// Alternate VBM and cutoff fitting, with an unrelated first trace.
	fit_UPS_base("ignored", "coef_edge", 1)
	fit_UPS_base("ignored", "coef_edge", 3)
	fit_UPS_base("ignored", "coef_BG", 4)
	fit_UPS_base("ignored", "coef_BG", 2)
	calc_VBM_or_Ecutoff_or_EA(1)
	calc_VBM_or_Ecutoff_or_EA(2)
	NVAR vbm    = root:Macro_VP:VBM_UPS
	NVAR cutoff = root:Macro_VP:Ecutoff_UPS
	VPT_Assert(abs(vbm + 1) < 1e-8 && abs(cutoff - 40 / 3) < 1e-8, "actual interleaved fits select source and kind")
	calc_IP_VP()
	NVAR ip = root:Macro_VP:IP_UPS
	VPT_Assert(abs(ip - (21.22 - (40 / 3 + 1))) < 1e-8, "unchanged single-analysis IP formula")
	WAVE edge    = coef_edge
	WAVE edgeVBM = coef_edge_VBM
	VPT_Assert(abs(edge[1] - 3) < 1e-8 && abs(edgeVBM[1] - 2) < 1e-8, "generic coefficient remains last successful kind")
	AppendToGraph measuredY vs otherX
	Cursor/P B, measuredY#1, 2
	variable p1, p2
	VPT_Assert(VP_ValidateCursors("A", "B", 3, p1, p2) < 0, "same Y with different X trace rejected")
	Cursor/P B, measuredY, 2
	Cursor/K B
	VPT_Assert(VP_ValidateCursors("A", "B", 3, p1, p2) < 0, "missing cursor rejected")
	DoWindow/K VPT_FitGraph
	VPT_REELSAxis()
	VPT_FitKeepsAxes()
	VPT_LongNameFit()
End

// Igor Pro 8 supports a maximum wave-name length of 255 bytes (Igor8 manual, Wave Names).
Function VPT_LongNameFit()

	string longName = "S"
	variable i
	for(i = 1; i < 255; i += 1)
		longName += "a"
	endfor
	Make/D/O/N=12 $longName
	WAVE longSource = $longName
	longSource = 2 * p + 1
	Duplicate/FREE longSource, original
	Display/N=VPT_LongNameGraph longSource
	string trace = StringFromList(0, TraceNameList("", ";", 1))
	Cursor/P A, $trace, 0
	Cursor/P B, $trace, 2
	Cursor/P E, $trace, 6
	Cursor/P F, $trace, 8
	fit_UPS_base("ignored", "coef_edge", 1)
	fit_UPS_base("ignored", "coef_edge", 3)
	VPT_Assert(strlen(NameOfWave(longSource)) == 255 && numpnts(longSource) == 12, "maximum-length measured source was not resized")
	Make/FREE/D/N=12 difference = abs(longSource[p] - original[p])
	VPT_Assert(sum(difference) == 0, "maximum-length measured source was not overwritten")
	string curves      = TraceNameList("", ";", 1)
	WAVE   vbmCurve    = TraceNameToWaveRef("", StringFromList(1, curves))
	WAVE   cutoffCurve = TraceNameToWaveRef("", StringFromList(2, curves))
	VPT_Assert(!WaveRefsEqual(vbmCurve, cutoffCurve) && !WaveRefsEqual(vbmCurve, longSource) && !WaveRefsEqual(cutoffCurve, longSource), "VBM and cutoff use distinct output waves")
	string reused = VP_FitCurveName(longSource, "_edge_fit_VBM", 1)
	VPT_Assert(cmpstr(reused, NameOfWave(vbmCurve)) == 0, "matching fit-curve provenance permits reuse")
	Note/K vbmCurve, "unrelated measurement"
	string protected = VP_FitCurveName(longSource, "_edge_fit_VBM", 1)
	VPT_Assert(cmpstr(protected, NameOfWave(vbmCurve)) != 0, "unrelated existing wave is preserved")
	DoWindow/K VPT_LongNameGraph
	DoWindow/K VPT_AnalysisPanel
End

// Invented values. On the uncorrected BE axis both edges shift by V_bias;
// IP(V) = 5.72 + 0.02 V by construction.
Function VPT_BiasWorkflow()

	VP_InitAnalysis()
	VP_ClearBiasValues()
	NVAR ip0   = root:Macro_VP:IP0_UPS
	WAVE biasW = root:Macro_VP:UPS_bias:Bias_V
	VPT_Assert(numpnts(biasW) == 3 && biasW[0] == -5 && biasW[2] == -10, "default biases nearest 0 V first")
	VPT_Assert(numtype(ip0) == 2, "cleared extrapolation is NaN")
	VPT_Assert(VP_SetBiasEdge(NaN, 1, 2, "") < 0 && VP_SetBiasEdge(-5, 1, NaN, "") < 0, "missing bias or value rejected")
	variable aborted = 0
	try
		VP_ExtrapolateBiasIP(0)
	catch
		aborted = 1
	endtry
	VPT_Assert(aborted && numtype(ip0) == 2, "extrapolation without any IP is refused")
	// Only -10 V analysed: one bias is enough.
	VPT_SetSyntheticBias(-10, "spec10")
	WAVE   vbmW  = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE   ecutW = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE   ipW   = root:Macro_VP:UPS_bias:IP_bias
	WAVE/T ecutS = root:Macro_VP:UPS_bias:Ecut_source
	VPT_Assert(abs(ipW[2] - 5.52) < 1e-9 && numtype(ipW[0]) == 2, "IP stored only for the analysed bias")
	VP_ExtrapolateBiasIP(0)
	VPT_Assert(abs(ip0 - 5.52) < 1e-9, "one bias gives its own IP")
	// The VBM of one spectrum and the cut-off of another are not combined.
	VP_SetBiasEdge(-7, 1, -6, "specA")
	VP_SetBiasEdge(-7, 2, 21.22 - 5.58 - 6, "specB")
	VPT_Assert(numtype(ipW[1]) == 2, "mixed spectra give no IP")
	NVAR selected = root:Macro_VP:UPS_bias_V
	SVAR status   = root:Macro_VP:UPS_sel_status
	VP_SelectBias(-7)
	VPT_Assert(strsearch(status, "different spectra", 0) >= 0, "status explains the mixed spectra")
	aborted = 0
	try
		VP_CalcBiasIP()
	catch
		aborted = 1
	endtry
	VPT_Assert(aborted, "Calculate IP refuses mixed spectra")
	VPT_SetSyntheticBias(-7, "spec7")
	VPT_Assert(abs(ipW[1] - 5.58) < 1e-9, "recalculating on one spectrum restores the IP")
	VP_ExtrapolateBiasIP(0)
	NVAR slope = root:Macro_VP:IP0_UPS_slope
	NVAR sigma = root:Macro_VP:IP0_UPS_sigma
	VPT_Assert(abs(ip0 - 5.72) < 1e-9 && abs(slope - 0.02) < 1e-9 && numtype(sigma) == 2, "two biases extrapolate without sigma")
	VPT_SetSyntheticBias(-5, "spec5")
	VP_ExtrapolateBiasIP(0)
	VPT_Assert(abs(ip0 - 5.72) < 1e-9 && sigma < 1e-8, "three biases extrapolate with sigma")
	// Each bias keeps its own state while another is selected.
	VP_SelectBias(-10)
	NVAR selVBM = root:Macro_VP:UPS_sel_VBM
	NVAR selIP  = root:Macro_VP:UPS_sel_IP
	VPT_Assert(selVBM == -9 && abs(selIP - 5.52) < 1e-9 && cmpstr(ecutS[2], "spec10") == 0, "-10 V state kept")
	VP_SelectBias(-5)
	VPT_Assert(selVBM == -4 && abs(selIP - 5.62) < 1e-9, "-5 V state kept")
	ecutW[0] = NaN
	VP_ExtrapolateBiasIP(0)
	VPT_Assert(abs(ip0 - 5.72) < 1e-9 && numtype(sigma) == 2, "NaN cell excludes its bias")
	VPT_SetSyntheticBias(-5, "spec5")
	Redimension/N=2 ipW
	VP_InitBiasTable()
	VPT_Assert(numpnts(ipW) == 3 && numtype(ipW[2]) == 2, "shortened column padded with NaN")
	VP_UpdateBiasIP()
	VPT_Assert(abs(ipW[2] - 5.52) < 1e-9, "padded IP recomputed from its edges")
	VPT_Assert(VP_RemoveBias(-7) == 0 && numpnts(biasW) == 2 && biasW[1] == -10, "bias removed with its values")
	VP_RemoveBias(-5)
	VPT_Assert(VP_RemoveBias(-10) < 0 && numpnts(biasW) == 1, "the last bias cannot be removed")
	VP_BiasRow(-5, 1)
	VP_BiasRow(-7, 1)
	VPT_SetSyntheticBias(-5, "spec5")
	VPT_SetSyntheticBias(-7, "spec7")
	VPT_CalcSelected()
	VPT_FillAndDraw()
End

// Calculate IP uses the selected bias tab and needs no open graph.
Function VPT_CalcSelected()

	NVAR selected = root:Macro_VP:UPS_bias_V
	VPT_Assert(strlen(WinName(0, 1)) == 0, "no graph is open for the headless calculation")
	VP_SelectBias(-7)
	VP_CalcBiasIP()
	NVAR ip   = root:Macro_VP:IP_UPS
	NVAR vbm  = root:Macro_VP:VBM_UPS
	NVAR ecut = root:Macro_VP:Ecutoff_UPS
	VPT_Assert(abs(ip - 5.58) < 1e-9 && vbm == -6, "Calculate IP reports the selected bias")
	selected = -2
	variable aborted = 0
	try
		VP_CalcBiasIP()
	catch
		aborted = 1
	endtry
	VPT_Assert(aborted, "a bias without a tab is refused")
	VP_SelectBias(-5)
End

Function VPT_FillAndDraw()

	NVAR ip0 = root:Macro_VP:IP0_UPS
	VPT_Assert(!VP_VBM0Ready(), "0 V VBM starts unset")
	variable aborted = 0
	try
		VP_FillUPSLEIPS()
	catch
		aborted = 1
	endtry
	VPT_Assert(aborted, "UPS-LEIPS fill requires the 0 V VBM")
	NVAR vbm0 = root:Macro_VP:VBM_0V
	vbm0 = 0.8
	variable/G root:Macro_VP:VP_VBM0_valid = 1
	NVAR       eaLEIPS                     = root:Macro_VP:EA_LEIPS
	eaLEIPS = 3.1
	variable/G root:Macro_VP:VP_EA_valid = 1
	VP_FillUPSLEIPS()
	NVAR vbmUL = root:Macro_VP:EF_minus_EVBM_UPSLEIPS
	NVAR ipUL  = root:Macro_VP:IP_UPSLEIPS
	NVAR eaUL  = root:Macro_VP:EA_UPSLEIPS
	VPT_Assert(vbmUL == 0.8 && abs(ipUL - 5.72) < 1e-9 && eaUL == 3.1, "UPS-LEIPS uses the 0 V VBM, IP(0 V), and EA")
	Make/O/D/N=3 biasedSource = p
	VP_RecordResult(biasedSource, 1)
	VPT_Assert(vbm0 == 0.8 && abs(ip0 - 5.72) < 1e-9, "a biased-spectrum VBM leaves the 0 V VBM and IP(0 V) unchanged")
	VP_ExtrapolateBiasIP(1)
	VPT_Assert(WinType("VP_IP_vs_bias") == 1 && WinType("VP_Ecut_vs_bias") == 1 && WinType("VP_VBM_vs_bias") == 1, "E_cut-off, E_VBM, and IP graphs created")
	GetWindow VP_Ecut_vs_bias, wsize
	variable cutLeft = V_left
	variable cutTop  = V_top
	GetWindow VP_VBM_vs_bias, wsize
	variable vbmLeft = V_left
	VPT_Assert(V_top == cutTop && cutLeft < vbmLeft, "E_VBM graph right of E_cut-off graph")
	GetWindow VP_IP_vs_bias, wsize
	VPT_Assert(V_top == cutTop && vbmLeft < V_left, "IP graph right of E_VBM graph")
	VPT_Assert(cutLeft == 322 && cutTop == (53 + 2 * 258), "bias graphs fill row 3 from column 2")
	VP_ExtrapolateBiasIP(1)
	VPT_Assert(ItemsInList(TraceNameList("VP_IP_vs_bias", ";", 1)) == 2 && ItemsInList(TraceNameList("VP_Ecut_vs_bias", ";", 1)) == 2, "redrawing does not duplicate traces")
	VPT_Assert(ItemsInList(TraceNameList("VP_VBM_vs_bias", ";", 1)) == 3, "E_VBM vs bias includes the 0 V VB marker trace")
	WAVE vbm0MarkerX = root:Macro_VP:UPS_bias:Bias_0V
	WAVE vbm0MarkerY = root:Macro_VP:UPS_bias:EVBM_0V_bias
	VPT_Assert(vbm0MarkerX[0] == 0 && abs(vbm0MarkerY[0] - 0.8) < 1e-9, "0 V VB marker sits at (0 V, VBM_0V)")
	WAVE fitVBM = root:Macro_VP:UPS_bias:fit_EVBM_bias
	VPT_Assert(abs(fitVBM(0) - 1) < 1e-9, "E_VBM fit line ignores the 0 V VB marker and fits biased points only")
	vbm0 = 1.35
	VP_SyncVBM0Marker()
	VPT_Assert(abs(vbm0MarkerY[0] - 1.35) < 1e-9 && abs(fitVBM(0) - 1) < 1e-9, "updating 0 V VB moves only the 0 V marker, never the bias fit")
	vbm0 = 0.8
	VP_SyncVBM0Marker()
	string fitText = StringByKey("TEXT", AnnotationInfo("VP_Ecut_vs_bias", "text_fit"), ":", ";")
	VPT_Assert(strsearch(fitText, "y = 0.980x + ", 0) >= 0, "E_cut-off fit equation shown")
	fitText = StringByKey("TEXT", AnnotationInfo("VP_IP_vs_bias", "text_fit"), ":", ";")
	VPT_Assert(strsearch(fitText, "y = ", 0) >= 0 && strsearch(fitText, "IP(0 V)", 0) < 0, "IP graph shows only the fit equation")
	// Open bias graphs follow table changes without being recreated.
	WAVE     fitIP    = root:Macro_VP:UPS_bias:fit_IP_bias
	variable ipAtZero = fitIP(0)
	VP_SetBiasEdge(-10, 2, 6.4, "spec10")
	VPT_Assert(abs(fitIP(0) - ipAtZero) > 1e-6 && ItemsInList(TraceNameList("VP_IP_vs_bias", ";", 1)) == 2, "IP fit line follows a changed bias in place")
	string ipText = StringByKey("TEXT", AnnotationInfo("VP_IP_vs_bias", "text_fit"), ":", ";")
	VPT_Assert(strsearch(ipText, num2str_for_VP(fitIP(0), "%.3f") + " eV", 0) >= 0, "IP equation follows the new fit")
	SVAR sample = root:Macro_VP:UPS_analysis:sample_name
	sample = "synthetic sample"
	SetVarProc_UPS_analysis_VP("", 0, "", "")
	VPT_Assert(strsearch(AnnotationInfo("VP_VBM_vs_bias", "text_sample_name"), "synthetic sample", 0) >= 0, "sample name follows in bias graphs")
	VPT_SetSyntheticBias(-10, "spec10")
	VP_ShowBiasTable()
	VPT_Assert(WinType("VP_bias_table") == 2, "bias table shown")
	VP_ClearBiasValues()
	VPT_Assert(WhichListItem("text_fit", AnnotationList("VP_IP_vs_bias")) < 0 && numtype(fitIP(0)) == 2, "cleared table removes fit lines and equations")
	// Plotting with only one bias (no slope, no text_fit) must not error when removing text_fit.
	VPT_SetSyntheticBias(-10, "spec10")
	VP_ExtrapolateBiasIP(1)
	VPT_Assert(WhichListItem("text_fit", AnnotationList("VP_IP_vs_bias")) < 0 && WhichListItem("text_fit", AnnotationList("VP_VBM_vs_bias")) < 0, "single-bias bias graphs plot cleanly without fit equation")
	DoWindow/K VP_IP_vs_bias
	DoWindow/K VP_Ecut_vs_bias
	DoWindow/K VP_VBM_vs_bias
	DoWindow/K VP_bias_table
	WAVE biasW = root:Macro_VP:UPS_bias:Bias_V
	WAVE ipW   = root:Macro_VP:UPS_bias:IP_bias
	VP_ClearBiasValues()
	VPT_Assert(numpnts(biasW) == 3 && numtype(ipW[0]) == 2 && numtype(ip0) == 2, "clearing keeps the bias tabs and removes values")
End

// Both edges of one synthetic spectrum at this bias.
Function VPT_SetSyntheticBias(variable bias, string source)

	variable vbm  = 1 + bias
	variable ecut = 21.22 - (5.72 + 0.02 * bias) + vbm
	VPT_Assert(VP_SetBiasEdge(bias, 1, vbm, source) == 0 && VP_SetBiasEdge(bias, 2, ecut, source) == 0, "bias edges stored")
End

// Invented REELS edge: fits on an *_Eloss axis give Eg directly; a kinetic-energy axis is 1000 − x.
Function VPT_REELSAxis()

	Make/O/D/N=12 reelsY, reels_Eloss = 10 + p, reels_KE = 10 + p
	reelsY[0, 2]  = 2 * reels_Eloss[p] - 20
	reelsY[3, 11] = 1
	NVAR eg = root:Macro_VP:Eg_REELS
	Display/N=VPT_REELSGraph reelsY vs reels_Eloss
	Cursor/P A, reelsY, 0
	Cursor/P B, reelsY, 2
	Cursor/P C, reelsY, 3
	Cursor/P D, reelsY, 5
	fit_UPS_base("ignored", "coef_edge", 1, label = "REELS")
	fit_UPS_base("ignored", "coef_BG", 2, label = "REELS")
	calc_VBM_or_Ecutoff_or_EA(4)
	VPT_Assert(abs(eg - 10.5) < 1e-8, "E_loss axis gives Eg without conversion")
	NVAR/Z savedEg = reelsY_Eg
	VPT_Assert(NVAR_Exists(savedEg) && abs(savedEg - 10.5) < 1e-8, "REELS band gap saved as _Eg")
	variable doubleElossAborted = 0
	try
		change_Ek_to_Eloss_REELS()
	catch
		doubleElossAborted = 1
	endtry
	VPT_Assert(doubleElossAborted, "already-converted E_loss graph is not converted twice")
	DoWindow/K VPT_REELSGraph
	Display/N=VPT_REELSGraph reelsY vs reels_KE
	Cursor/P A, reelsY, 0
	Cursor/P B, reelsY, 2
	Cursor/P C, reelsY, 3
	Cursor/P D, reelsY, 5
	fit_UPS_base("ignored", "coef_edge", 1, label = "REELS")
	fit_UPS_base("ignored", "coef_BG", 2, label = "REELS")
	calc_VBM_or_Ecutoff_or_EA(4)
	VPT_Assert(abs(eg - 989.5) < 1e-8, "kinetic-energy axis is converted to E_loss")
	WAVE/Z edgeREELS = reelsY_edge_fit_REELS
	WAVE/Z bgREELS   = reelsY_BG_fit_REELS
	VPT_Assert(WaveExists(edgeREELS) && WaveExists(bgREELS), "REELS fit curves use the REELS suffix")
	// Flat (Shift) and sloped backgrounds share one curve; repeated clicks add nothing.
	fit_UPS_base("ignored", "coef_BG", 5, label = "REELS")
	fit_UPS_base("ignored", "coef_BG", 5, label = "REELS")
	fit_UPS_base("ignored", "coef_BG", 2, label = "REELS")
	fit_UPS_base("ignored", "coef_BG", 5, label = "REELS")
	VPT_Assert(ItemsInList(WaveList("reelsY_BG_fit_REELS*", ";", "")) == 1, "background refits reuse one curve")
	VPT_Assert(ItemsInList(TraceNameList("VPT_REELSGraph", ";", 1)) == 3, "no extra background traces appended")
	GetWindow VPT_REELSGraph, hook(VP_snap)
	VPT_Assert(strsearch(S_value, "VP_CursorSnapHook", 0) >= 0, "graphs with fit lines keep cursors on the spectrum")
	// Without the hook a cursor can sit on the fit line; snapping puts it back.
	SetWindow VPT_REELSGraph, hook(VP_snap)=$""
	Cursor/P C, reelsY_edge_fit_REELS, 1
	VPT_Assert(VP_SnapCursorToSpectrum("VPT_REELSGraph", "C") == 1, "cursor on a fit line is moved")
	VPT_Assert(cmpstr(StringByKey("TNAME", CsrInfo(C, "VPT_REELSGraph")), "reelsY") == 0, "cursor back on the measured spectrum")
	WAVE edgeLine = reelsY_edge_fit_REELS
	VPT_Assert(abs(reels_KE[pcsr(C, "VPT_REELSGraph")] - pnt2x(edgeLine, 1)) <= 0.5, "cursor kept at the nearest X")
	VPT_Assert(VP_SnapCursorToSpectrum("VPT_REELSGraph", "C") == 0, "cursor already on the spectrum is left alone")
	Cursor/P C, reelsY_edge_fit_REELS, 0
	variable aborted = 0
	try
		fit_UPS_base("ignored", "coef_BG", 5, label = "REELS")
	catch
		aborted = 1
	endtry
	VPT_Assert(aborted && ItemsInList(WaveList("reelsY_edge_fit_REELS_*", ";", "")) == 0, "a fit line is not accepted as the spectrum")
	DoWindow/K VPT_REELSGraph
End

// Invented steep edge on a reversed, autoscaled axis: fitting must not widen the view.
Function VPT_FitKeepsAxes()

	Make/O/D/N=40 keepX = p, keepY = (p < 12) ? (100 - 10 * p) : 0
	Display/N=VPT_AxisGraph keepY vs keepX
	SetAxis/A/R bottom
	DoUpdate/W=VPT_AxisGraph
	GetAxis/W=VPT_AxisGraph/Q bottom
	variable bottomStart = V_min
	variable bottomEnd   = V_max
	GetAxis/W=VPT_AxisGraph/Q left
	variable leftStart = V_min
	variable leftEnd   = V_max
	Cursor/P A, keepY, 2
	Cursor/P B, keepY, 6
	Cursor/P C, keepY, 20
	Cursor/P D, keepY, 30
	fit_UPS_base("ignored", "coef_edge", 1)
	fit_UPS_base("ignored", "coef_BG", 2)
	DoUpdate/W=VPT_AxisGraph
	GetAxis/W=VPT_AxisGraph/Q bottom
	VPT_Assert(V_min == bottomStart && V_max == bottomEnd && V_min > V_max, "reversed bottom range kept after fitting")
	VPT_Assert(strsearch(StringByKey("SETAXISFLAGS", AxisInfo("VPT_AxisGraph", "bottom")), "/R", 0) >= 0, "reverse setting kept for Autoscale Axes")
	ButtonProc_6_VP("")
	VPT_Assert(strsearch(StringByKey("SETAXISFLAGS", AxisInfo("VPT_AxisGraph", "bottom")), "/R", 0) >= 0, "X exp keeps reverse setting on Binding Energy axis")
	VPT_Assert(strsearch(StringByKey("SETAXISFLAGS", AxisInfo("VPT_AxisGraph", "left")), "/R", 0) < 0, "a normal axis is not marked reversed")
	GetAxis/W=VPT_AxisGraph/Q left
	VPT_Assert(V_min == leftStart && V_max == leftEnd, "left range kept after fitting")
	WAVE edgeCurve = TraceNameToWaveRef("VPT_AxisGraph", StringFromList(1, TraceNameList("VPT_AxisGraph", ";", 1)))
	VPT_Assert(WaveMin(edgeCurve) >= (leftStart - 1e-9) && WaveMax(edgeCurve) <= (leftEnd + 1e-9), "edge line drawn only inside the visible range")
	DoWindow/K VPT_AxisGraph
	Display/N=VPT_AxisGraph
	AppendToGraph/R keepY vs keepX
	Cursor/P A, keepY, 2
	Cursor/P B, keepY, 6
	fit_UPS_base("ignored", "coef_edge", 1)
	string fitTrace = StringFromList(1, TraceNameList("VPT_AxisGraph", ";", 1))
	VPT_Assert(cmpstr(StringByKey("YAXIS", TraceInfo("VPT_AxisGraph", fitTrace, 0)), "right") == 0, "fit line uses the right axis of its trace")
	DoWindow/K VPT_AxisGraph
End

// Invented VB and LEIPS spectra: the UPS-LEIPS graph follows the fields without rescaling.
Function VPT_UPSLEIPSGraph()

	VP_InitAnalysis()
	NVAR vbmUL = root:Macro_VP:EF_minus_EVBM_UPSLEIPS
	NVAR ipUL  = root:Macro_VP:IP_UPSLEIPS
	NVAR eaUL  = root:Macro_VP:EA_UPSLEIPS
	vbmUL = 1
	ipUL  = 6
	eaUL  = 3
	Make/O/D/N=50 ulVBX = 10 - 0.4 * p, ulVBY = p, ulLX = -10 + 0.4 * p, ulLY = 50 - p
	Display/N=VPT_VBGraph ulVBY vs ulVBX
	Display/N=VPT_LEIPSGraph ulLY vs ulLX
	draw_UPSLEIPS_graph()
	string graph = VP_CurrentUPSLEIPSGraph()
	VPT_Assert(strlen(graph) > 0 && WinType(graph) == 1, "UPS-LEIPS graph created and targeted")
	GetWindow $graph, wsize
	VPT_Assert(V_left == 0 && V_top == (53 + 3 * 258), "UPS-LEIPS graph in row 4, column 1")
	VPT_Assert(strsearch(StringByKey("SETAXISFLAGS", AxisInfo(graph, "bottom")), "/R", 0) >= 0, "UPS-LEIPS energy axis stays reversed after freezing")
	// A graph flipped by an older version is set back when it is selected.
	GetAxis/W=$graph/Q bottom
	variable leftEnd  = V_min
	variable rightEnd = V_max
	SetAxis/W=$graph bottom, rightEnd, leftEnd
	VP_SelectUPSLEIPSGraph(graph)
	DoUpdate/W=$graph
	GetAxis/W=$graph/Q bottom
	VPT_Assert(V_min == leftEnd && V_max == rightEnd && strsearch(StringByKey("SETAXISFLAGS", AxisInfo(graph, "bottom")), "/R", 0) >= 0, "selecting a flipped UPS-LEIPS graph reverses its energy axis again")
	WAVE moved = ulLX_UPSLEIPS
	VPT_Assert(abs(moved[0] - (-10 + 1 - 6)) < 1e-9, "LEIPS shifted by EF - EVBM - IP")
	DoUpdate/W=$graph
	Make/FREE/D/N=6 ranges
	VPT_AxisRanges(graph, ranges)
	ipUL = 7
	VP_UpdateUPSLEIPSGraph()
	VPT_Assert(abs(moved[0] - (-10 + 1 - 7)) < 1e-9, "a new IP moves the LEIPS trace")
	DoUpdate/W=$graph
	Make/FREE/D/N=6 after
	VPT_AxisRanges(graph, after)
	Make/FREE/D/N=6 difference = abs(after[p] - ranges[p])
	VPT_Assert(sum(difference) == 0, "plot range unchanged when parameters change")
	DrawAction/W=$graph/L=ProgFront commands
	VPT_Assert(strsearch(S_recreation, "IP= 7.00 eV", 0) >= 0, "annotations follow the new IP")
	NVAR uo = root:Macro_VP:UL_UPS_yoff
	NVAR um = root:Macro_VP:UL_UPS_ymul
	NVAR lo = root:Macro_VP:UL_LEIPS_yoff
	NVAR lm = root:Macro_VP:UL_LEIPS_ymul
	NVAR xl = root:Macro_VP:UL_xleft
	NVAR xr = root:Macro_VP:UL_xright
	uo = 5
	um = 2
	lo = -3
	lm = 0.5
	xl = 8
	xr = -6
	VP_ApplyUPSLEIPSView()
	string upsInfo   = TraceInfo(graph, GetUserData(graph, "", "VP_upsTrace"), 0)
	string leipsInfo = TraceInfo(graph, GetUserData(graph, "", "VP_leipsTrace"), 0)
	VPT_Assert(strsearch(upsInfo, "offset(x)={0,5}", 0) >= 0 && strsearch(upsInfo, "muloffset(x)={0,2}", 0) >= 0, "UPS Y offset and multiplier applied")
	VPT_Assert(strsearch(leipsInfo, "offset(x)={0,-3}", 0) >= 0 && strsearch(leipsInfo, "muloffset(x)={0,0.5}", 0) >= 0, "LEIPS Y offset and multiplier applied")
	DoUpdate/W=$graph
	GetAxis/W=$graph/Q bottom
	VPT_Assert(V_min == 8 && V_max == -6, "X ends applied in screen order")
	VP_ResetUPSLEIPSView(3)
	DoUpdate/W=$graph
	VPT_AxisRanges(graph, after)
	difference = abs(after[p] - ranges[p])
	VPT_Assert(uo == 0 && um == 1 && lo == 0 && lm == 1 && sum(difference) == 0, "reset restores offsets and the first range")
	// Results reach the fields and the graph without Fill, unless switched off.
	NVAR auto = root:Macro_VP:UL_autofill
	NVAR vbm0 = root:Macro_VP:VBM_0V
	auto = 1
	vbm0 = 0.9
	variable/G root:Macro_VP:VP_VBM0_valid = 1
	VP_AutoFillUPSLEIPS()
	VPT_Assert(vbmUL == 0.9 && abs(moved[0] - (-10 + 0.9 - 7)) < 1e-9, "0 V VBM fills the field and moves LEIPS")
	VP_ClearBiasValues()
	VPT_SetSyntheticBias(-10, "ul10")
	VPT_Assert(abs(ipUL - 5.52) < 1e-9, "a new bias IP refreshes IP(0 V) and the field")
	auto = 0
	vbm0 = 0.7
	VP_AutoFillUPSLEIPS()
	VPT_Assert(vbmUL == 0.9, "automatic update can be switched off")
	auto = 1
	variable/G root:Macro_VP:VP_VBM0_valid = 0
	VP_ClearBiasValues()
	// With both graphs linked, the click order no longer matters.
	VP_LinkTabGraph(0, "VPT_VBGraph")
	VP_LinkTabGraph(2, "VPT_LEIPSGraph")
	SVAR step1 = root:Macro_VP:UL_step1
	VPT_Assert(strsearch(step1, "VPT_VBGraph", 0) >= 0, "step ① shows the linked VB graph")
	DoWindow/F VPT_VBGraph
	draw_UPSLEIPS_graph()
	string linkedGraph = VP_CurrentUPSLEIPSGraph()
	WAVE   upsWave     = TraceNameToWaveRef(linkedGraph, GetUserData(linkedGraph, "", "VP_upsTrace"))
	VPT_Assert(cmpstr(linkedGraph, graph) != 0 && WaveRefsEqual(upsWave, ulVBY), "linked graphs used regardless of the click order")
	DoWindow/K $linkedGraph
	VP_LinkTabGraph(0, "")
	VP_LinkTabGraph(2, "")
	VPT_Assert(strsearch(step1, "click", 0) >= 0, "lines ask for clicks again without links")
	DoWindow/K $graph
	DoWindow/K VPT_LEIPSGraph
	DoWindow/K VPT_VBGraph
	VPT_Assert(strlen(VP_CurrentUPSLEIPSGraph()) == 0 && VP_UpdateUPSLEIPSGraph() == 0, "a closed graph is ignored")
End

Function VPT_AxisRanges(string graph, WAVE ranges)

	GetAxis/W=$graph/Q bottom
	ranges[0] = V_min
	ranges[1] = V_max
	GetAxis/W=$graph/Q left
	ranges[2] = V_min
	ranges[3] = V_max
	GetAxis/W=$graph/Q right
	ranges[4] = V_min
	ranges[5] = V_max
End

// Invented spectrum with a VBM edge (A-D) and a cut-off (E-H), as in VPT_FitIntegration.
Function VPT_LiveFit()

	VP_InitAnalysis()
	VP_ClearBiasValues()
	Make/O/D/N=12 liveX = 50 - 2 * p, liveY = 0
	liveY[0, 2] = 2 * liveX[p] + 2
	liveY[6, 8] = 3 * liveX[p] - 40
	Display/N=VPT_LiveGraph liveY vs liveX
	VPT_Assert(WhichListItem("VPT_LiveGraph", VP_GraphMenuList()) >= 0 && WhichListItem("(none)", VP_GraphMenuList()) == 0, "graph select box lists open graphs")
	VP_LinkBiasGraph(-7, "VPT_LiveGraph")
	VPT_Assert(VP_BiasForGraph("VPT_LiveGraph") == -7 && cmpstr(VP_BiasGraph(-7), "VPT_LiveGraph") == 0, "graph linked to -7 V")
	VP_LinkBiasGraph(-5, "VPT_LiveGraph")
	VPT_Assert(VP_BiasForGraph("VPT_LiveGraph") == -5 && strlen(VP_BiasGraph(-7)) == 0, "a graph belongs to one bias at a time")
	VP_LinkBiasGraph(-7, "VPT_LiveGraph")
	VP_BiasRow(-3, 1)
	VPT_Assert(cmpstr(VP_BiasGraph(-7), "VPT_LiveGraph") == 0, "link follows its bias when rows are sorted")
	VP_RemoveBias(-3)
	Cursor/P A, liveY, 0
	Cursor/P B, liveY, 2
	Cursor/P C, liveY, 3
	Cursor/P D, liveY, 5
	Cursor/P E, liveY, 6
	Cursor/P F, liveY, 8
	Cursor/P G, liveY, 9
	Cursor/P H, liveY, 11
	NVAR       live                       = root:Macro_VP:UPS_live_fit
	variable/G root:Macro_VP:VP_panel_tab = 1
	live = 0
	VPT_Assert(VP_LiveFit("VPT_LiveGraph", "A") == 0, "live fit off does nothing")
	live = 1
	VP_UpdateLiveHooks()
	GetWindow VPT_LiveGraph, hook(VP_live)
	VPT_Assert(strsearch(S_value, "VP_LiveFitHook", 0) >= 0, "live fit hook installed on the linked graph")
	// Put cursors places A-H one at a time; half-placed pairs must not reach an Abort.
	Cursor/K B
	VPT_Assert(!VP_LiveCanFit(0) && VP_LiveFit("VPT_LiveGraph", "A") == 0, "a pair with one cursor is skipped before fitting")
	Cursor/P B, liveY, 2
	VPT_Assert(VP_LiveCanFit(0) && !VP_LiveCanCalc(1), "no background yet: fit allowed, calculation skipped")
	VPT_Assert(VP_LiveFit("VPT_LiveGraph", "A") == 0, "VBM edge alone is an incomplete state, skipped quietly")
	VPT_Assert(VP_LiveFit("VPT_LiveGraph", "C") == 1, "moving C refits the background and calculates the VBM")
	VPT_Assert(VP_LiveCanCalc(1), "edge and background of one source allow the calculation")
	VPT_Assert(VP_LiveFit("VPT_LiveGraph", "E") == 0, "cut-off edge alone is skipped quietly")
	VPT_Assert(VP_LiveFit("VPT_LiveGraph", "H") == 1, "moving H refits the background and calculates the cut-off")
	WAVE     vbmW  = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE     ecutW = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE     ipW   = root:Macro_VP:UPS_bias:IP_bias
	variable row   = VP_BiasRow(-7, 0)
	VPT_Assert(abs(vbmW[row] + 1) < 1e-8 && abs(ecutW[row] - 40 / 3) < 1e-8, "live fit stores VBM and cut-off in the linked bias")
	VPT_Assert(abs(ipW[row] - (21.22 - (40 / 3 + 1))) < 1e-8, "live fit updates the IP of the linked bias")
	NVAR selected = root:Macro_VP:UPS_bias_V
	VPT_Assert(selected == -7, "live fit selects the linked bias")
	VPT_Assert(strsearch(AnnotationInfo("VPT_LiveGraph", "label_IP"), "IP = ", 0) >= 0, "IP label drawn on the spectrum graph")
	VPT_LiveFitOtherTabs()
	live = 0
	VP_UpdateLiveHooks()
	GetWindow VPT_LiveGraph, hook(VP_live)
	VPT_Assert(strlen(S_value) == 0, "live fit hook removed when switched off")
	DoWindow/K VPT_LiveGraph
	VPT_Assert(strlen(VP_BiasGraph(-7)) == 0, "a closed graph is no longer linked")
	VP_ClearBiasValues()
End

// The same toggle drives ① VB, ③ LEIPS and REELS through each tab's linked graph.
Function VPT_LiveFitOtherTabs()

	NVAR vbm0 = root:Macro_VP:VBM_0V
	NVAR ea   = root:Macro_VP:EA_LEIPS
	NVAR eg   = root:Macro_VP:Eg_REELS
	VP_LinkTabGraph(0, "")
	VP_LinkTabGraph(2, "")
	VP_LinkTabGraph(4, "")
	VPT_Assert(strlen(VP_LinkedGraphForControl("t0_edge")) == 0, "no link: fit buttons keep using the top graph")
	VP_LinkTabGraph(0, "VPT_LiveGraph")
	VPT_Assert(cmpstr(VP_LinkedGraphForControl("t0_edge"), "VPT_LiveGraph") == 0, "tab ① fit button targets its linked graph")
	VPT_Assert(strlen(VP_BiasGraph(-7)) == 0, "linking a graph to tab ① unlinks it from bias tabs")
	VPT_Assert(strlen(VP_LinkedGraphForControl("button0")) == 0 && strlen(VP_LinkedGraphForControl("t2_fit")) == 0, "old panel controls and the LEET column keep the top graph")
	VP_LinkBiasGraph(-7, "VPT_LiveGraph")
	VPT_Assert(strlen(VP_TabGraph(0)) == 0, "linking a graph to a bias unlinks it from tab ①")
	VPT_Assert(cmpstr(VP_LinkedGraphForControl("t1_calc"), VP_BiasGraph(-7)) == 0, "tab ② buttons target the graph of the selected bias")
	VP_LinkBiasGraph(-7, "")
	variable/G root:Macro_VP:VP_panel_tab = 0
	VPT_Assert(VP_LiveFit("VPT_LiveGraph", "C") == 1 && abs(vbm0 + 1) < 1e-8, "VB tab: live fit gives the 0 V VBM")
	VPT_Assert(cmpstr(VP_TabGraph(0), "VPT_LiveGraph") == 0, "first successful live fit links the VB graph")
	// Even while tab ② is open, moving cursors on the linked 0 V VB graph updates VBM_0V and never mutates the bias table.
	variable/G root:Macro_VP:VP_panel_tab = 1
	VP_SelectBias(-7)
	WAVE     vbmW    = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE     ipW     = root:Macro_VP:UPS_bias:IP_bias
	variable row7    = VP_BiasRow(-7, 0)
	variable oldVBM7 = vbmW[row7]
	variable oldIP7  = ipW[row7]
	vbm0 = 99
	VPT_Assert(VP_LiveFit("VPT_LiveGraph", "C") == 1 && abs(vbm0 + 1) < 1e-8, "linked VB graph still updates 0 V VBM while tab ② is open")
	VPT_Assert(vbmW[row7] == oldVBM7 && ipW[row7] == oldIP7, "linked VB live fit never overwrites bias table values")
	WAVE liveX, liveY
	Duplicate/O liveX, otherX
	Duplicate/O liveY, otherY
	Display/N=VPT_OtherGraph otherY vs otherX
	Cursor/P A, otherY, 0
	Cursor/P B, otherY, 2
	Cursor/P C, otherY, 3
	Cursor/P D, otherY, 5
	variable/G root:Macro_VP:VP_panel_tab = 0
	VPT_Assert(VP_LiveFit("VPT_OtherGraph", "C") == 0, "VB tab ignores graphs other than its linked graph")
	// Tab ② must not adopt an unlinked graph that has no cut-off cursors (A-D only), even when the selected bias is unlinked.
	variable/G root:Macro_VP:VP_panel_tab = 1
	VP_SelectBias(-5)
	VPT_Assert(VP_LiveFit("VPT_OtherGraph", "C") == 0 && strlen(VP_BiasGraph(-5)) == 0, "bias tab ignores unlinked graph without cut-off cursors")
	variable/G root:Macro_VP:VP_panel_tab = 2
	VP_LinkTabGraph(2, "VPT_OtherGraph")
	VPT_Assert(VP_LiveFit("VPT_OtherGraph", "A") == 0, "LEIPS CBM edge alone is skipped quietly")
	VPT_Assert(VP_LiveFit("VPT_OtherGraph", "C") == 1 && abs(ea + 1) < 1e-8, "LEIPS tab: live fit gives EA")
	VPT_LiveFitLEET()
	DoWindow/F VPT_OtherGraph
	variable/G root:Macro_VP:VP_panel_tab = 4
	VP_LinkTabGraph(4, "VPT_OtherGraph")
	VPT_Assert(VP_LiveFit("VPT_OtherGraph", "C") == 0, "REELS tab: background cursors C/D are not live-updated")
	VPT_Assert(VP_LiveFit("VPT_OtherGraph", "D") == 0, "REELS tab: cursor D is not live-updated")
	VPT_Assert(VP_LiveFit("VPT_OtherGraph", "A") == 1 && abs(eg - 1001) < 1e-8, "REELS tab: onset edge live fit gives the band gap")
	WAVE/Z reelsCurve = otherY_edge_fit_REELS
	VPT_Assert(WaveExists(reelsCurve), "REELS live fit uses the REELS curve names")
	variable/G root:Macro_VP:VP_panel_tab = 3
	VP_LinkTabGraph(4, "")
	VPT_Assert(VP_LiveFit("VPT_OtherGraph", "C") == 0, "UPS-LEIPS tab does not fit unlinked graphs")
	VP_LinkTabGraph(2, "VPT_OtherGraph")
	DoWindow/K VPT_OtherGraph
	VPT_Assert(strlen(VP_TabGraph(2)) == 0, "closed LEIPS graph is no longer linked")
	VP_LinkTabGraph(0, "")
	VP_LinkBiasGraph(-7, "VPT_LiveGraph")
	variable/G root:Macro_VP:VP_VBM0_valid = 0
	variable/G root:Macro_VP:VP_EA_valid   = 0
	variable/G root:Macro_VP:VP_panel_tab  = 1
	DoWindow/F VPT_LiveGraph
End

// Loaded spectra fill four columns: VB, IP -5/-7/-10 V in row 1, LEET... in row 2.
Function VPT_GraphGrid()

	KillVariables/Z root:Macro_VP:plotn
	STRUCT Rect position
	calc_graph_position(position)
	VPT_Assert(position.left == 0 && position.top == 53, "first spectrum in row 1, column 1 even when plotn starts missing")
	calc_graph_position(position)
	calc_graph_position(position)
	calc_graph_position(position)
	VPT_Assert(position.left == (3 * 322) && position.top == 53, "fourth spectrum in row 1, column 4")
	calc_graph_position(position)
	VPT_Assert(position.left == 0 && position.top == (53 + 258), "fifth spectrum starts row 2")
	VP_GraphSlot(3, 1, position)
	VPT_Assert(position.left == 966 && position.right == (966 + 321) && position.bottom == (position.top + 229), "slot rectangle")
	KillVariables/Z root:Macro_VP:plotn
End

// Tab ③ on the LEET graph: A/B run the Gaussian LEET(der) fit, never a linear edge.
Function VPT_LiveFitLEET()

	variable/G root:Macro_VP:VP_panel_tab = 2
	Make/O/D/N=101 leetX = -8 + 0.04 * p, synth_der_CPS = 10 * exp(-((leetX[p] + 6) / 0.5)^2)
	Display/N=VPT_LEETGraph synth_der_CPS vs leetX
	SetWindow VPT_LEETGraph, userdata(VP_role)="LEET"
	Cursor/P A, synth_der_CPS, 30
	Cursor/P B, synth_der_CPS, 70
	VPT_Assert(VP_IsLEETGraph("VPT_LEETGraph"), "LEET graph recognised")
	VPT_Assert(VP_LiveFit("VPT_LEETGraph", "A") == 1, "LEET graph: live fit runs the Gaussian peak fit")
	WAVE peak = root:Macro_VP:W_coef_Epeak_LEET_der
	VPT_Assert(abs(peak[2] + 6) < 1e-4, "Gaussian peak position fitted")
	VPT_Assert(ItemsInList(WaveList("synth_der_CPS_*fit*", ";", "")) == 0, "no linear fit line on the LEET graph")
	VPT_Assert(VP_LiveFit("VPT_LEETGraph", "C") == 0, "only A/B are used on the LEET graph")
	SetWindow VPT_LEETGraph, userdata(VP_role)=""
	Cursor/K A
	Cursor/K B
	Make/O/D/N=101 plainY = synth_der_CPS
	AppendToGraph plainY vs leetX
	Cursor/P A, plainY, 30
	Cursor/P B, plainY, 70
	VPT_Assert(!VP_IsLEETGraph("VPT_LEETGraph") && VP_LiveFit("VPT_LEETGraph", "A") == 0, "unlinked graph without a LEIPS role gets no linear fit")
	DoWindow/K VPT_LEETGraph
	variable/G root:Macro_VP:VP_panel_tab = 2
End
