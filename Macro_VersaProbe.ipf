#pragma TextEncoding = "UTF-8"
#pragma rtGlobals    = 3 // Use modern global access method and strict wave access.

// Macro versa Probe v9.0.1
// Requirements: IgorPro64 v8.0

Menu "Macros"
	SubMenu "Macro_VersaProbe_v9_0_1"
		"XPSload_VP,load XPS data (csv) outputted by Multipak ", XPSload_VP()
		"XPSsave_VP(),Save txt data for CasaXPS", XPSsave_VP()
		"Casaload_All(),load XPS data (csv) outputted by CasaXPS ", Casaload_All()
		"UPS_analysis", UPS_analysis_new()
		"Copytraces2(), Copytraces: 2nd active to active graph/SV", Copytraces2()
		"CopyTracesWithOffset_VP(), Copy traces with offset", CopyTracesWithOffset_VP()
		"Initialize copy offset and increment...", PromptCopyOffset_VP()
		"Fit EF from cursor A and B", ButtonProc_FitEF_BE_AB("")

	End
End

Macro UPS_analysis_new()
	VP_InitAnalysis()
	UPS_analysis()
	SetDataFolder root:
EndMacro

Macro ec()
	string ab = GetScrapText()
	DoAlert 1, "Execute this clipboard text as Igor commands?\r\r" + ab
	if(V_flag == 1)
		Execute/P ab
	endif
EndMacro

Macro XPSload_VP()
	Newdatafolder/O/S root:Macro_VP
	variable/G plotn
	string/G   Xlist
	string/G   Ylist

	do
		XPSload1_VP()
	while(1)
EndMacro

Function XPSload1_VP()

	VP_LoadSpectrumCSV(-1)
End

// One file per click: same setup as XPSload_VP without its repeat loop.
Function VP_LoadOnce()

	NewDataFolder/O root:Macro_VP
	NVAR/Z plotn = root:Macro_VP:plotn
	if(!NVAR_Exists(plotn))
		variable/G root:Macro_VP:plotn = 0
	endif
	SVAR/Z xl = root:Macro_VP:Xlist
	if(!SVAR_Exists(xl))
		string/G root:Macro_VP:Xlist = ""
	endif
	SVAR/Z yl = root:Macro_VP:Ylist
	if(!SVAR_Exists(yl))
		string/G root:Macro_VP:Ylist = ""
	endif
	XPSload1_VP()
End

Function ButtonProc_load_once_VP(string ctrlName) : ButtonControl

	VP_LoadOnce()
End

// Shared staged CSV import; derivative=-1 uses XPS axes, 0/1 use LEET axes.
Function VP_LoadSpectrumCSV(variable derivative)

	SetDataFolder root:
	string Filename      = ""
	string Filepath      = ""
	string columnInfoStr = ""

	variable a
	string fileFilters = "csv file :.csv;"
	OPEN/D/R/F=fileFilters/Z=2 a
	Filename = S_fileName
	Filepath = S_fileName

	if(cmpstr(Filename, "") == 0)
		abort
	endif

	format_filename_VP(Filename)
	columnInfoStr += "N=" + Filename + ";"

	DFREF staging = NewFreeDataFolder()
	SetDataFolder staging
	LoadWave/A/Q/J/K=2/V={"", "\t,", 0, 0}/B=columnInfoStr Filepath
	print "output " + Filename

	WAVE/Z/T Fname = $(Filename)
	if(!WaveExists(Fname))
		SetDataFolder root:
		Abort "Could not load spectrum CSV. No spectra were imported."
	endif
	Make/FREE/D/N=0 checkX, checkY, checkStarts, checkCounts
	Make/FREE/T/N=0 checkRegions
	if(VP_ParseBlocks(Fname, checkX, checkY, checkRegions, checkStarts, checkCounts) < 0)
		SetDataFolder root:
		Abort "Invalid spectrum CSV. No spectra were imported."
	endif
	SetDataFolder root:
	NewDataFolder/O/S $Filename
	variable status = VP_ImportBlocks(Fname, Filename, derivative, 1)
	KillWaves Fname
	if(status < 0)
		Abort "Invalid spectrum CSV: expected five header rows and at least two finite X,Y points per region. No spectra were imported."
	endif
End

Function graphstyle_VP()

	ModifyGraph margin(left)=60, margin(bottom)=43, expand=-1, gfSize=12, width=226.772
	ModifyGraph height=170.079
	ModifyGraph lSize=1.5
	ModifyGraph tick=2

	if(strlen(AxisInfo("", "right")) == 0)
		ModifyGraph mirror=1
	else
		ModifyGraph mirror(bottom)=1
	endif
	ModifyGraph nticks(left)=4, nticks(bottom)=10
	ModifyGraph font="Arial"
	ModifyGraph minor=1
	ModifyGraph sep(left)=10
	ModifyGraph fSize=14
	ModifyGraph noLabel=0
	Label left, "\\Z16\\f01\r Intensity / a.u. "
	Label bottom, "\\Z16\\f01Binding Energy / eV"
	SetAxis/A/R bottom
End

Macro XPSsave_VP()

	setdatafolder root:
	XPSsave1_VP()
EndMacro

Function XPSsave1_VP()

	SVAR/Z xl = root:Macro_VP:Xlist
	SVAR/Z yl = root:Macro_VP:Ylist
	if(!SVAR_Exists(xl) || !SVAR_Exists(yl))
		Abort "No loaded spectra found to save."
	endif
	int i    = 0
	int imax = min(itemsinlist(xl), itemsinlist(yl))
	string output, filename
	if(imax <= 0)
		Abort "No loaded spectra found to save."
	endif

	NewPath/O/M="input save path name" pathname1
	if(V_Flag)
		print "You chose to cancel."
		return -1
	endif

	print "The number of item is " + num2str(imax)

	for(i = 0; i < imax; i++)
		print StringFromList(i, xl)
		output   = StringFromList(i, xl) + ";" + StringFromList(i, yl)
		filename = ParseFilePath(0, StringFromList(i, yl), ":", 1, 0) + ".txt"
		Save/O/J/B/M="\r\n"/P=pathname1 output as filename
	endfor
End

Macro Casaload()
	Newdatafolder/O/S root:Macro_VP
	Make/O/N=(13, 3) root:Macro_VP:ColorforXPS = {{0, 48059, 35980, 19018, 32896, 32896, 65535, 65535, 54414, 32767, 51632, 64342, 52428}, {0, 17733, 44461, 32125, 25700, 32896, 32896, 40349, 65535, 65535, 46669, 33959, 52425}, {0, 16962, 18247, 48059, 41634, 0, 49344, 28527, 32767, 59884, 65535, 65535, 1}}
	variable/G plotcas

	do
		Casaload1()
	while(1)
EndMacro

Function Casaload1()

	setdataFolder root:
	variable a
	string   Filepath
	string Filename      = ""
	string fileFilters   = "csv file :.csv;"
	string columnInfoStr = ""
	OPEN/D/R/F=fileFilters/Z=2 a

	Filename = S_fileName
	Filepath = S_fileName

	Filename = ParseFilePath(0, Filename, ":", 1, 0)
	Filename = ParseFilePath(0, Filename, ".", 0, 0)

	if(cmpstr(Filename, "") == 0)
		abort
	endif
	if(GrepString(Filename[0], "[0-9]"))
		Filename = "a" + Filename
	endif
	Filename       = CleanupName(Filename, 0)
	columnInfoStr += "N=" + Filename + ";"

	DFREF staging = NewFreeDataFolder()
	SetDataFolder staging
	LoadWave/A/Q/J/K=2/V={"", "\t,", 0, 0}/B=columnInfoStr Filepath

	WAVE/Z/T dataw = $(Filename)
	if(!WaveExists(dataw))
		SetDataFolder root:
		Abort "Could not load CasaXPS CSV. No numeric waves were imported."
	endif
	SetDataFolder root:
	NewDataFolder/O/S $Filename
	string importedNames = ""
	if(VP_ImportCasa(dataw, Filename, importedNames) < 0)
		Abort "Invalid CasaXPS CSV: missing B.E. header or invalid numeric columns. No numeric waves were imported."
	endif
	variable wavst  = 0
	variable wavlst = ItemsInList(importedNames)
	variable i
	string wavname = ""
	STRUCT Rect graph_pos
	calc_graph_position(graph_pos)

	string wavnam0
	Display/W=(graph_pos.left, graph_pos.top, graph_pos.right, graph_pos.bottom)

	for(i = wavst + 1; i < wavlst; i++)
		wavname = StringFromList(i, importedNames)
		wavnam0 = StringFromList(0, importedNames)
		appendtograph $(wavname) vs $(wavnam0)

	endfor

	graphstyle_VP()

	Textbox/C/N=text0/F=0/A=LC/X=5/Y=40.00 "\f01" + Filename
	waveclear dataw

End

Function xpscolorset(variable i, variable j)

	j = mod(i, 12)

	WAVE Clrwav = root:Macro_VP:ColorforXPS
	ModifyGraph/Z rgb[i]=(Clrwav[j][0], Clrwav[j][1], Clrwav[j][2])
	waveclear Clrwav
End

Macro Casaload_All()
	//Load the csv data outputted by "save tab ASCII" in CasaXPS.
	// please select "Columns of Tables"

	print "Start CasaLoad_All()"

	Newdatafolder/O/S root:Macro_VP
	variable/G root:Macro_VP:plotn
	Make/O/N=(13, 3) root:Macro_VP:ColorforXPS = {{0, 48059, 35980, 19018, 32896, 32896, 65535, 65535, 54414, 32767, 51632, 64342, 52428}, {0, 17733, 44461, 32125, 25700, 32896, 32896, 40349, 65535, 65535, 46669, 33959, 52425}, {0, 16962, 18247, 48059, 41634, 0, 49344, 28527, 32767, 59884, 65535, 65535, 1}}
	variable/G plotcas
	do
		Casaload_All1()
	while(1)
EndMacro

Function Casaload_All1()

	setdatafolder root:

	variable a
	string   Filepath
	string Filename      = ""
	string fileFilters   = "csv file :.csv;"
	string columnInfoStr = ""
	OPEN/D/R/F=fileFilters/Z=2 a

	Filename = S_fileName
	Filepath = S_fileName

	Filename = ParseFilePath(0, Filename, ":", 1, 0)
	Filename = ParseFilePath(0, Filename, ".", 0, 0)

	if(cmpstr(Filename, "") == 0)
		abort
	endif
	if(GrepString(Filename[0], "[0-9]"))
		Filename = "a" + Filename
	endif
	Filename = CleanupName(Filename, 0)
	DFREF staging = NewFreeDataFolder()
	SetDataFolder staging
	string rawName = "VP_CasaRaw"
	columnInfoStr += "N=" + rawName + ";"

	LoadWave/A/Q/J/K=2/V={"", "\t,", 0, 0}/B=columnInfoStr Filepath

	WAVE/Z/T wl = $rawName
	if(!WaveExists(wl))
		SetDataFolder root:
		Abort "Could not load CasaXPS CSV. No numeric waves were imported."
	endif

	print "load file is " + Filepath

	grep/Q/E="Characteristic"/INDX wl
	WAVE tes = W_index

	tes -= 1

	variable elenum = numpnts(tes)
	if(elenum < 1)
		SetDataFolder root:
		Abort "Invalid CasaXPS CSV: no Characteristic region headers found."
	endif
	print "The number of region is " + num2str(elenum)
	insertpoints elenum, 1, tes
	tes[elenum] = numpnts(wl)

	if(VP_ValidateCasaRegions(wl, tes) < 0)
		SetDataFolder root:
		Abort "Invalid CasaXPS region: expected a B.E. header and at least two finite numeric rows. No numeric waves were imported."
	endif
	variable i, j, imax

	imax = numpnts(tes)
	string xl   = ""
	string xbuf = ""
	for(i = 0; i < (imax - 1); i++)
		j     = tes[i] + 2
		wl[j] = replacestring(" ", wl[j], "")
		wl[j] = replacestring("\"", wl[j], "")
		wl[j] = replacestring(".", wl[j], "")
		wl[j] = replacestring("/2", wl[j], "")

		xbuf = StringFromList(2, wl[j], ",")
		if(cmpstr(xbuf, "") == 0)
			xl = removelistitem(i + 1, AddListItem("reg" + num2str(i + 1), xl, ";", i), ";")
		else
			xl = AddListItem(xbuf, xl, ";", ItemsInList(xl))
		endif
	endfor

	Prompt xl, "Enter region name:"
	DoPrompt "Enter region name", xl
	if(V_flag)
		SetDataFolder root:
		return -1
	endif
	print "The names of regions are as follows: "
	print xl

	string wavbuf = ""
	NewDataFolder/O $("root:" + Filename)
	for(i = 0; i < elenum; i++)

		SetDataFolder staging
		wavbuf = (Filename) + "_" + num2str(i + 1) + "_" + StringFromList(i, xl, ";")
		wavbuf = VP_UniqueWaveName(wavbuf)
		Duplicate/RMD=[tes[i], tes[i + 1] - 1] wl, $(wavbuf)
		Casaload_All2(wavbuf, Filename)
		SetDataFolder staging
		killwaves $(wavbuf)
	endfor
	killwaves $rawName, tes
	SetDataFolder root:
	waveclear wl, tes

End

Function Casaload_All2(string wavnam, string fn)

	WAVE/T dataw = $(wavnam)
	setdataFolder root:
	NewdataFolder/O/S $("root:" + fn + ":'" + wavnam + "'")

	string importedNames = ""
	if(VP_ImportCasa(dataw, wavnam, importedNames) < 0)
		Abort "Invalid CasaXPS CSV: missing B.E. header or invalid numeric columns. No numeric waves were imported."
	endif
	variable wavst  = 0
	variable wavlst = ItemsInList(importedNames)
	variable i
	string wavname = ""
	STRUCT Rect graph_pos
	calc_graph_position(graph_pos)

	string wavnam0
	Display/W=(graph_pos.left, graph_pos.top, graph_pos.right, graph_pos.bottom)

	WAVE     Clrwav = root:Macro_VP:ColorforXPS
	variable l      = 0

	for(i = wavst + 1; i < wavlst; i++)
		wavname = StringFromList(i, importedNames)
		wavnam0 = StringFromList(0, importedNames)
		appendtograph $(wavname) vs $(wavnam0)
		l = mod((i - wavst - 1), 13)
		ModifyGraph rgb[i - wavst - 1]=(Clrwav[l][0], Clrwav[l][1], Clrwav[l][2]), mode[i - wavst - 1]=7, hbFill[i - wavst - 1]=2, toMode[i - wavst - 1]=1

	endfor

	graphstyle_VP()

	ModifyGraph mode[0]=3, marker[0]=8, opaque[0]=1, msize[0]=2, rgb[0]=(0, 0, 0), mrkThick[0]=0.5
	if((wavlst - wavst) >= 3)
		ModifyGraph rgb[wavlst - 2 - wavst - 1]=(34952, 34952, 34952), mode[wavlst - 2 - wavst - 1]=0
	endif
	ModifyGraph rgb[wavlst - 1 - wavst - 1]=(65535, 0, 0), mode[wavlst - 1 - wavst - 1]=0
	reorderTraces _front_, {$(StringFromList(0, traceNameList("", ";", 1 + 4), ";"))}
	Textbox/C/N=text0/F=0/A=LC/X=5/Y=40.00 "\f01" + ParseFilePath(0, replacestring(fn, wavnam, ""), "_", 1, 0)
	waveclear dataw, Clrwav

	setdatafolder root:
End

Function Copytracesold() // second active window to active window

	setdataFolder root:
	killstrings/Z fldrSav0
	string text1 = WinRecreation(stringfromlist(1, winlist("*", ";", "win:1")), 0)
	WAVE/T p1    = ListToTextWave(text1, "\r")
	p1 = replaceString("\t", p1, "")

	string dtb = getDataFolder(1)
	Execute p1[2]
	Execute p1[3]
	p1[4] = replaceString(ParseFilePath(0, p1[4], " ", 0, 0) + " " + ParseFilePath(0, p1[4], " ", 0, 1) + " ", p1[4], "AppendToGraph ")
	p1[4] = replaceString(" as ", p1[4], " //")
	Execute p1[4]

	grep/Q/E="Label"/INDX p1
	WAVE tes = W_index

	variable imax = tes[0] - 1

	int i = 0
	for(i = 5; i < imax; i++)
		Execute/Z p1[i]
	endfor

	setdataFolder $(dtb)
	killstrings/Z fldrSav0
	killwaves tes

	waveclear p1, tes
	setdatafolder root:

End

Function Copytraces2() // second active window to active window

	string graphs = winlist("*", ";", "win:1")
	if(ItemsInList(graphs) < 2)
		Abort "Open at least two graph windows to copy traces."
	endif
	setdataFolder root:
	killstrings/Z fldrSav0
	string text1 = WinRecreation(stringfromlist(1, graphs), 0)
	WAVE/T p1    = ListToTextWave(text1, "\r")
	p1 = replaceString("\t", p1, "")

	string dtb = getDataFolder(1)

	grep/Q/E="Label"/INDX p1
	WAVE tes = W_index

	variable imax = (numpnts(tes) > 0) ? (tes[0] - 1) : numpnts(p1)

	int i = 0
	for(i = 2; i < imax; i++)
		if(stringmatch(p1[i], "*Display*") == 1)
			p1[i] = replaceString(ParseFilePath(0, p1[i], " ", 0, 0) + " " + ParseFilePath(0, p1[i], " ", 0, 1) + " ", p1[i], "AppendToGraph ")
			p1[i] = replaceString(" as ", p1[i], " //")
		endif

		Execute/Z p1[i]
	endfor

	setdataFolder $(dtb)
	killstrings/Z fldrSav0
	killwaves tes

	waveclear p1, tes
	setdatafolder root:

End

Function offsetgraph_VP()

	NVAR/Z oftC = root:Macro_VP:oftCP
	NVAR/Z intC = root:Macro_VP:intCP
	if(!NVAR_Exists(oftC) || !NVAR_Exists(intC))
		Abort "Initialize copy offset and increment first."
	endif

	variable i, imax

	string graphs = winlist("*", ";", "win:1")
	if(ItemsInList(graphs) < 2)
		Abort "Open at least two graph windows to offset copied traces."
	endif
	string tlist = tracenameList(stringfromlist(1, graphs), ";", 1 + 4)
	imax = itemsInList(tlist)

	for(i = 0; i < imax; i++)
		ModifyGraph/Z offset($(stringfromlist(i, tlist)))={0, oftC * intC}
	endfor
	intC += 1
End

// Prompt defaults come from saved experiment values; cancel changes nothing.
Function PromptCopyOffset_VP()

	variable offsetValue = NumVarOrDefault("root:Macro_VP:oftCP", 0)
	variable increment   = NumVarOrDefault("root:Macro_VP:intCP", 1)
	Prompt offsetValue, "Offset value"
	Prompt increment, "Increment (recommended: 1)"
	DoPrompt "Initialize copy offset", offsetValue, increment
	if(V_flag)
		return -1
	endif
	initCopyOffset_VP(offsetValue, increment)
	return 0
End

Function initCopyOffset_VP(variable offsetValue, variable increment)

	Newdatafolder/O/S root:Macro_VP
	variable/G oftCP = offsetValue
	variable/G intCP = increment
	setdatafolder root:
End

Function CopyTracesWithOffset_VP()

	Copytraces2()
	offsetgraph_VP()
End

// label overrides the curve-name suffix (e.g. "REELS"); coefficients keep their VBM/Ecut names.
Function fit_UPS_base(string name_savedata, string name_of_coef, variable typ, [string label])

	if(typ < 1 || typ > 5)
		Abort "Unknown fit kind."
	endif
	string cursors = StringFromList(typ - 1, "A;C;E;G;C")
	string second  = StringFromList(typ - 1, "B;D;F;H;C")
	variable p1, p2
	if(VP_ValidateCursors(cursors, second, SelectNumber(typ == 5, 3, 1), p1, p2) < 0)
		Abort "Place fit cursors on the same source Y/X trace with enough finite points and distinct X values."
	endif
	WAVE   Ywave  = CsrWaveRef($cursors)
	WAVE/Z Xwave  = CsrXWaveRef($cursors)
	DFREF  folder = GetWavesDataFolderDFR(Ywave)
	if(cmpstr(StringByKey("VP_output", note(Ywave), "=", ";"), "fit_curve") == 0)
		Abort "The cursors are on a fit line. Put them on the measured spectrum."
	endif
	Make/FREE/D/N=2 coefficients
	if(typ == 5)
		coefficients[0] = Ywave[p1]
		coefficients[1] = 0
	else
		variable V_fitError = 0
		if(WaveExists(Xwave))
			CurveFit/Q/N line, kwCWave=coefficients, Ywave[p1, p2]/X=Xwave
		else
			CurveFit/Q/N line, kwCWave=coefficients, Ywave[p1, p2]
		endif
		if(V_fitError || numtype(coefficients[0]) || numtype(coefficients[1]))
			Abort "Line fit failed. Existing coefficients were preserved."
		endif
	endif
	VP_StoreLine(Ywave, coefficients, typ, sourceX = Xwave)
	// Name fit curves from the cursor source, never the first graph trace.
	string suffix = SelectString(typ == 3 || typ == 4, "VBM", "Ecut")
	string role   = SelectString(typ == 1 || typ == 3, "BG", "edge")
	if(!ParamIsDefault(label) && strlen(label))
		suffix = label
	endif
	// A flat (kind 5) and a sloped (kind 2) background replace each other in one curve.
	variable curveKind = SelectNumber(typ == 5, typ, 2)
	name_savedata = VP_FitCurveName(Ywave, "_" + role + "_fit_" + suffix, curveKind)
	// Draw the line only inside the range on screen, on the axes of the fitted trace,
	// then restore that range so autoscaled axes do not grow to the whole line.
	string graph = WinName(0, 1)
	string trace = StringByKey("TNAME", CsrInfo($cursors))
	string xaxis = StringByKey("XAXIS", TraceInfo(graph, trace, 0))
	string yaxis = StringByKey("YAXIS", TraceInfo(graph, trace, 0))
	DoUpdate/W=$graph
	GetAxis/W=$graph/Q $xaxis
	variable xStart = V_min
	variable xEnd   = V_max
	GetAxis/W=$graph/Q $yaxis
	variable yStart    = V_min
	variable yEnd      = V_max
	variable intercept = coefficients[0]
	variable slope     = coefficients[1]
	Make/FREE/D/N=2 segment
	VP_ClipLine(intercept, slope, xStart, xEnd, yStart, yEnd, segment)
	Make/D/O/N=2 folder:$name_savedata
	WAVE fit = folder:$name_savedata
	SetScale/I x, segment[0], segment[1], "", fit
	fit = intercept + slope * x
	Note/K fit, "VP_source=" + GetWavesDataFolder(Ywave, 2) + ";VP_kind=" + suffix + ";VP_output=fit_curve;VP_curve_kind=" + num2str(curveKind) + ";"
	string fitTrace = VP_TraceOfWave(graph, fit)
	if(strlen(fitTrace) == 0)
		VP_AppendOnAxes(graph, fit, xaxis, yaxis)
		fitTrace = VP_TraceOfWave(graph, fit)
		if(strlen(fitTrace))
			ModifyGraph/W=$graph rgb($fitTrace)=(1, 16019, 65535)
		endif
	endif
	VP_SetAxisRange(graph, xaxis, xStart, xEnd)
	VP_SetAxisRange(graph, yaxis, yStart, yEnd)
	SetWindow $graph, hook(VP_snap)=VP_CursorSnapHook
	return 0
End

// ---- cursors stay on the measured spectrum ----
// Dragging snaps a cursor to the nearest trace, which can be a fit line. Graphs with
// fit lines carry this hook; a cursor that lands on a fit line (a wave whose note
// names its VP_source) goes back to that source at the nearest X.
Function VP_CursorSnapHook(STRUCT WMWinHookStruct &s)

	if(s.eventCode == 7 && strlen(s.cursorName))
		VP_SnapCursorToSpectrum(s.winName, s.cursorName)
	endif
	return 0
End

Function VP_SnapCursorToSpectrum(string graph, string cursorName)

	string info = CsrInfo($cursorName, graph)
	if(strlen(info) == 0)
		return 0
	endif
	WAVE/Z onTrace = TraceNameToWaveRef(graph, StringByKey("TNAME", info))
	if(!WaveExists(onTrace))
		return 0
	endif
	string sourcePath = StringByKey("VP_source", note(onTrace), "=", ";")
	WAVE/Z source     = $sourcePath
	if(strlen(sourcePath) == 0 || !WaveExists(source) || WaveRefsEqual(source, onTrace))
		return 0
	endif
	string sourceTrace = VP_TraceOfWave(graph, source)
	if(strlen(sourceTrace) == 0)
		return 0
	endif
	variable index = VP_NearestPoint(graph, sourceTrace, hcsr($cursorName, graph))
	if(index < 0)
		return 0
	endif
	Cursor/P/W=$graph $cursorName, $sourceTrace, index
	return 1
End

// First trace of the graph that plots this wave, or "".
Function/S VP_TraceOfWave(string graph, WAVE wv)

	string traces = TraceNameList(graph, ";", 1)
	string   trace
	variable i
	for(i = 0; i < ItemsInList(traces); i += 1)
		trace = StringFromList(i, traces)
		WAVE/Z candidate = TraceNameToWaveRef(graph, trace)
		if(WaveExists(candidate) && WaveRefsEqual(candidate, wv))
			return trace
		endif
	endfor
	return ""
End

// Point of the trace nearest to x (its X wave, or its X scaling), or -1.
Function VP_NearestPoint(string graph, string trace, variable x)

	WAVE/Z ywave = TraceNameToWaveRef(graph, trace)
	WAVE/Z xwave = XWaveRefFromTrace(graph, trace)
	if(!WaveExists(ywave) || numpnts(ywave) == 0 || numtype(x))
		return -1
	endif
	if(!WaveExists(xwave))
		return VP_ClampPoint(round((x - DimOffset(ywave, 0)) / DimDelta(ywave, 0)), numpnts(ywave))
	endif
	variable best     = -1
	variable distance = Inf
	variable i
	for(i = 0; i < min(numpnts(xwave), numpnts(ywave)); i += 1)
		if(numtype(xwave[i]) == 0 && abs(xwave[i] - x) < distance)
			distance = abs(xwave[i] - x)
			best     = i
		endif
	endfor
	return best
End

// Sets the axis ends in screen order (left/bottom first, as GetAxis returns them).
// SetAxis without /R clears the axis "reverse" setting, and a later Autoscale Axes
// would then flip a binding-energy axis; /R keeps it for reversed ranges.
Function VP_SetAxisRange(string graph, string axis, variable startValue, variable endValue)

	if(startValue > endValue)
		SetAxis/W=$graph/R $axis, startValue, endValue
	else
		SetAxis/W=$graph $axis, startValue, endValue
	endif
End

// X range of y = intercept + slope * x inside the visible box. Axis ends may be in
// either order (reversed axes). Returns 0 if the line crosses the box, -1 if not.
Function VP_ClipLine(variable intercept, variable slope, variable xa, variable xb, variable ya, variable yb, WAVE segment)

	variable xlo = min(xa, xb)
	variable xhi = max(xa, xb)
	variable ylo = min(ya, yb)
	variable yhi = max(ya, yb)
	variable x1, x2, lo, hi
	Redimension/D/N=2 segment
	segment[0] = xlo
	segment[1] = xhi
	if(slope == 0)
		return (intercept >= ylo && intercept <= yhi) ? 0 : -1
	endif
	x1 = (ylo - intercept) / slope
	x2 = (yhi - intercept) / slope
	lo = max(xlo, min(x1, x2))
	hi = min(xhi, max(x1, x2))
	if(hi <= lo)
		return -1
	endif
	segment[0] = lo
	segment[1] = hi
	return 0
End

// Appends a waveform to the same (possibly right/top/free) axes as an existing trace.
Function VP_AppendOnAxes(string graph, WAVE wv, string xaxis, string yaxis)

	variable right = cmpstr(StringByKey("AXTYPE", AxisInfo(graph, yaxis)), "right") == 0
	variable top   = cmpstr(StringByKey("AXTYPE", AxisInfo(graph, xaxis)), "top") == 0
	if(right && top)
		AppendToGraph/W=$graph/R=$yaxis/T=$xaxis wv
	elseif(right)
		AppendToGraph/W=$graph/R=$yaxis/B=$xaxis wv
	elseif(top)
		AppendToGraph/W=$graph/L=$yaxis/T=$xaxis wv
	else
		AppendToGraph/W=$graph/L=$yaxis/B=$xaxis wv
	endif
End

Function ButtonProc_REELS_BG_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	VP_FitBackground("")
End

// Shift fits a flat background at cursor C; otherwise a line through cursors C and D.
Function VP_FitBackground(string label)

	variable kind = SelectNumber((GetKeyState(0) & 4) != 0, 2, 5)
	fit_UPS_base("", "coef_BG", kind, label = label)
End

Function ButtonProc_REELS_edge_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	fit_UPS_base("", "coef_edge", 1, label = "REELS")
End

Function ButtonProc_REELS_bg_label_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	VP_FitBackground("REELS")
End

Function calc_VBM_or_Ecutoff_or_EA(variable typ, [variable quiet])

	if(typ < 1 || typ > 4)
		Abort "Unknown result kind."
	endif
	WAVE/Z source = VP_ResultSource(typ)
	if(!WaveExists(source))
		Abort "Select the source spectrum with a fit cursor and refit both lines for this calculation."
	endif
	DFREF data_folder = GetWavesDataFolderDFR(source)

	variable keys = GetKeyState(0)

	string   suffix    = SelectString(typ == 2, "VBM", "Ecut")
	WAVE/Z   coef_BG   = data_folder:$("coef_BG_" + suffix)
	WAVE/Z   coef_edge = data_folder:$("coef_edge_" + suffix)
	variable edgeKind  = SelectNumber(typ == 2, 1, 3)
	variable bgKind    = SelectNumber(typ == 2, 2, 4)
	if(!VP_CoefMatches(coef_edge, source, edgeKind) || !VP_CoefMatches(coef_BG, source, bgKind))
		Abort "Refit both edge and background for this source and fit kind. Legacy generic coefficients are preserved but cannot identify their source."
	endif
	if(cmpstr(StringByKey("VP_xsource", note(coef_edge), "=", ";"), StringByKey("VP_xsource", note(coef_BG), "=", ";")) != 0)
		Abort "Edge and background were fitted with different X sources. Refit both lines on one trace."
	endif
	variable x = VP_Intersection(coef_edge, coef_BG)
	if(numtype(x))
		Abort "Cannot calculate an intersection: nonfinite or parallel fitted lines."
	endif
	string label_VBM = num2str(x) + " eV"

	switch(typ) // numeric switch
		case 1: // execute if case matches expression
			if(ParamIsDefault(quiet) || !quiet)
				print "EVBM= " + label_VBM
			endif
			label_VBM = "\\f02E\\f00\\BVBM\\M = " + label_VBM
			TextBox/C/N=label_VBM/F=0/A=RC/X=4.0/Y=40.00/B=1 label_VBM

			variable/G data_folder:$(VP_SuffixedName(NameOfWave(source), "_VBM")) = x
			NVAR       VBM_UPS                                                    = root:Macro_VP:VBM_UPS
			VBM_UPS = x
			VP_RecordResult(source, 1)
			break // exit from switch
		case 2:
			if(ParamIsDefault(quiet) || !quiet)
				print "Ecutoff= " + label_VBM
			endif
			label_VBM = "\\f02E\\f00\\Bcut-off\\M = " + label_VBM
			TextBox/C/N=label_Ecutoff/F=0/A=RC/X=4.0/Y=29/B=1 label_VBM
			variable/G data_folder:$(VP_SuffixedName(NameOfWave(source), "_Ecutoff")) = x
			NVAR       Ecutoff_UPS                                                    = root:Macro_VP:Ecutoff_UPS
			Ecutoff_UPS = x
			VP_RecordResult(source, 2)

			break
		case 3:
			if(ParamIsDefault(quiet) || !quiet)
				print "EA= " + label_VBM
			endif
			label_VBM = "EA = " + label_VBM
			TextBox/C/N=label_EA/F=0/A=LC/X=4.00/Y=28.00/B=1 label_VBM
			variable/G data_folder:$(VP_SuffixedName(NameOfWave(source), "_EA")) = x

			NVAR EA_LEIPS = root:Macro_VP:EA_LEIPS
			EA_LEIPS = x
			variable/G root:Macro_VP:VP_EA_valid  = 1
			string/G   root:Macro_VP:VP_EA_source = GetWavesDataFolder(source, 2)
			VP_AutoFillUPSLEIPS()

			break
		case 4: //REELS

			// Fits on the E_loss axis (X wave *_Eloss) already give Eg; a kinetic-energy
			// axis is converted. Shift keeps the legacy "no conversion" override.
			if(!(keys & 4) && !StringMatch(StringByKey("VP_xsource", note(coef_edge), "=", ";"), "*_Eloss"))
				x = 1000 - x
			endif

			label_VBM = num2str(x) + " eV"

			if(ParamIsDefault(quiet) || !quiet)
				print "Eg= " + label_VBM
			endif
			label_VBM = "\\f02E\\f00\\Bg\\M = " + label_VBM
			TextBox/C/N=label_REELS/F=0/A=LC/X=4.00/Y=28.00/B=1 label_VBM
			variable/G data_folder:$(VP_SuffixedName(NameOfWave(source), "_Eg")) = x

			NVAR Eg_REELS = root:Macro_VP:Eg_REELS
			Eg_REELS = x
			variable/G root:Macro_VP:VP_Eg_valid  = 1
			string/G   root:Macro_VP:VP_Eg_source = GetWavesDataFolder(source, 2)

			break
		default:
			Abort "Unknown result kind."
	endswitch
End

Function calc_IP_VP()

	if(!VP_IPReady())
		Abort "Calculate VBM and cutoff before calculating IP."
	endif
	NVAR value_VBM     = root:Macro_VP:VBM_UPS
	NVAR value_Ecutoff = root:Macro_VP:Ecutoff_UPS

	variable IP       = VP_UPS_hv - (value_Ecutoff - value_VBM)
	string   label_IP = "IP = " + num2str(IP) + " eV"
	print "IP= hν - (Ecutoff - EVBM) = 21.22 - (" + num2str(value_Ecutoff) + " - " + num2str(value_VBM) + ") = " + num2str(IP) + " eV"
	TextBox/C/N=label_IP/F=0/A=RC/X=4.0/Y=18.5/B=1 label_IP

	string label_VBM = num2str(value_VBM) + " eV"
	print "EVBM= " + label_VBM
	label_VBM = "\\f02E\\f00\\BVBM\\M = " + label_VBM
	TextBox/C/N=label_VBM/F=0/A=RC/X=4.0/Y=40.00/B=1 label_VBM

	string label_Ecutoff = num2str(value_Ecutoff) + " eV"
	print "Ecutoff= " + label_Ecutoff
	label_Ecutoff = "\\f02E\\f00\\Bcut-off\\M = " + label_Ecutoff
	TextBox/C/N=label_Ecutoff/F=0/A=RC/X=4.0/Y=29/B=1 label_Ecutoff

	NVAR IP_UPS = root:Macro_VP:IP_UPS
	IP_UPS = IP
	variable/G root:Macro_VP:VP_IP_valid = 1

End

Function ButtonProc_VBM_VP(string ctrlName) : ButtonControl

	calc_VBM_or_Ecutoff_or_EA(1)
End

Function ButtonProc_1_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	fit_UPS_base(NameOfWave(WaveRefIndexed("", 0, 1)) + "_edge_fit_VBM", "coef_edge", 1)
End

Function ButtonProc_1_2_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	fit_UPS_base(NameOfWave(WaveRefIndexed("", 0, 1)) + "_edge_fit_Ecut", "coef_edge", 3)
End

Function ButtonProc_2_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	fit_UPS_base(NameOfWave(WaveRefIndexed("", 0, 1)) + "_BG_fit_VBM", "coef_BG", 2)
End

Function ButtonProc_2_2_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	fit_UPS_base(NameOfWave(WaveRefIndexed("", 0, 1)) + "_BG_fit_Ecut", "coef_BG", 4)
End

Function ButtonProc_Ecut_VP(string ctrlName) : ButtonControl

	calc_VBM_or_Ecutoff_or_EA(2)
End

// Controls named t<N>_* belong to tab N; the others are always visible.
// Flow arrows are redrawn per tab by VP_DrawTabGuides.
Window UPS_analysis() : Panel
	PauseUpdate; Silent 1 // building window...
	NewPanel/W=(1288, 53, 1748, 699) as "UPS_analysis" // right of the 4-column graph grid
	ModifyPanel fixedSize=1
	TabControl vp_tabs, pos={6.00, 6.00}, size={448.00, 572.00}, proc=VP_TabProc, fSize=12
	TabControl vp_tabs, tabLabel(0)="① VB (0 V)", tabLabel(1)="② IP(bias)", tabLabel(2)="③ LEIPS"
	TabControl vp_tabs, tabLabel(3)="④ UPS–LEIPS", tabLabel(4)="REELS", value=0

	// ① UPS valence band measured at 0 V: Edge → BG → Calc
	Button t0_load, pos={16.00, 36.00}, size={200.00, 30.00}, proc=ButtonProc_load_once_VP, title="Load UPS spectrum (*.csv)", fSize=14
	PopupMenu t0_graph, pos={16.00, 84.00}, size={420.00, 20.00}, proc=VP_TabGraphPopProc, fSize=12, title="VB graph:"
	PopupMenu t0_graph, mode=1, popvalue="(none)", value=#"VP_GraphMenuList()"
	Button t0_cursor, pos={16.00, 112.00}, size={200.00, 26.00}, proc=ButtonProc_for_VB_fitting_VP, title="Put cursors A–D", fSize=14
	Button t0_edge, pos={16.00, 160.00}, size={200.00, 32.00}, proc=ButtonProc_1_VP, title="VBM edge", fSize=15
	Button t0_bg, pos={16.00, 214.00}, size={200.00, 32.00}, proc=ButtonProc_2_VP, title="BG(VBM)", fSize=15
	Button t0_calc, pos={16.00, 268.00}, size={200.00, 32.00}, proc=ButtonProc_VBM0_VP, title="Calc VBM", fSize=16
	SetVariable t0_vbm, pos={16.00, 310.00}, size={200.00, 22.00}, title="\\f02E\\f00\\BVBM\\M (0 V) / eV:", fSize=13
	SetVariable t0_vbm, format="%.3f", limits={-Inf, Inf, 0}, noedit=1, value=root:Macro_VP:VBM_0V
	Button t0_copy, pos={16.00, 342.00}, size={200.00, 26.00}, proc=ButtonProc_extract_VP, title="Copy values to clipboard", fSize=13
	TitleBox t0_note, pos={236.00, 112.00}, size={200.00, 60.00}, frame=0, fSize=12, fixedSize=1, title="Measure without bias. This VBM\r(E\\BF\\M − E\\BVBM\\M) is used for the\rUPS–LEIPS graph (tab ④)."

	// ② UPS with applied bias. One sub-tab per bias keeps its own VBM, cut-off and IP.
	Button t1_load, pos={16.00, 34.00}, size={432.00, 28.00}, proc=ButtonProc_3_VP, title="Load UPS spectra (*.csv)", fSize=14
	PopupMenu t1_graph, pos={22.00, 126.00}, size={406.00, 20.00}, proc=VP_BiasGraphPopProc, title="Spectrum graph:", fSize=12
	PopupMenu t1_graph, mode=1, popvalue="(none)", value=#"VP_GraphMenuList()"
	Button t1_cursor, pos={125.00, 156.00}, size={200.00, 24.00}, proc=ButtonProc_for_IP_fitting_VP, title="Put cursors A–H", fSize=14
	SetVariable t1_newbias, pos={16.00, 70.00}, size={170.00, 22.00}, title="New bias / V:", fSize=13
	SetVariable t1_newbias, limits={-Inf, Inf, 1}, value=root:Macro_VP:UPS_new_bias
	Button t1_addbias, pos={192.00, 68.00}, size={110.00, 24.00}, proc=ButtonProc_add_bias_VP, title="Add bias tab", fSize=13
	Button t1_rmbias, pos={308.00, 68.00}, size={140.00, 24.00}, proc=ButtonProc_remove_bias_VP, title="Remove this tab…", fSize=13
	TabControl t1_biastabs, pos={12.00, 98.00}, size={436.00, 354.00}, proc=VP_BiasTabProc, fSize=12, appearance={os9}
	TabControl t1_biastabs, tabLabel(0)="-5 V", value=0, userdata(count)="1"
	Button t1_edge, pos={238.00, 206.00}, size={190.00, 28.00}, proc=ButtonProc_1_VP, title="VBM edge", fSize=15
	Button t1_cutedge, pos={22.00, 206.00}, size={190.00, 28.00}, proc=ButtonProc_1_2_VP, title="Cut-off edge", fSize=15
	Button t1_bg, pos={238.00, 252.00}, size={190.00, 28.00}, proc=ButtonProc_2_VP, title="BG(VBM)", fSize=15
	Button t1_cutbg, pos={22.00, 252.00}, size={190.00, 28.00}, proc=ButtonProc_2_2_VP, title="BG(Cut-off)", fSize=15
	Button t1_vbmcalc, pos={238.00, 298.00}, size={190.00, 28.00}, proc=ButtonProc_bias_VBM_VP, title="Calc VBM", fSize=15
	Button t1_cutcalc, pos={22.00, 298.00}, size={190.00, 28.00}, proc=ButtonProc_bias_cutoff_VP, title="Calc Cut-off", fSize=15
	SetVariable t1_vbm, pos={238.00, 332.00}, size={190.00, 20.00}, title="\\f02E\\f00\\BVBM\\M / eV:", fSize=13
	SetVariable t1_vbm, format="%.3f", limits={-Inf, Inf, 0}, noedit=1, value=root:Macro_VP:UPS_sel_VBM
	SetVariable t1_cut, pos={22.00, 332.00}, size={190.00, 20.00}, title="\\f02E\\f00\\Bcut-off\\M / eV:", fSize=13
	SetVariable t1_cut, format="%.3f", limits={-Inf, Inf, 0}, noedit=1, value=root:Macro_VP:UPS_sel_Ecut
	Button t1_calc, pos={125.00, 368.00}, size={200.00, 28.00}, proc=ButtonProc_bias_IP_VP, title="Calculate IP", fSize=16
	SetVariable t1_ip, pos={125.00, 402.00}, size={200.00, 20.00}, title="IP / eV:", fSize=13
	SetVariable t1_ip, format="%.3f", limits={-Inf, Inf, 0}, noedit=1, value=root:Macro_VP:UPS_sel_IP
	TitleBox t1_status, pos={22.00, 428.00}, size={406.00, 18.00}, frame=0, fSize=11, fixedSize=1, variable=root:Macro_VP:UPS_sel_status
	Button t1_table, pos={16.00, 460.00}, size={140.00, 26.00}, proc=ButtonProc_bias_table_VP, title="Show bias table", fSize=13
	Button t1_copy, pos={162.00, 460.00}, size={140.00, 26.00}, proc=ButtonProc_extract_VP, title="Copy values", fSize=13
	Button t1_clear, pos={308.00, 460.00}, size={140.00, 26.00}, proc=ButtonProc_bias_clear_VP, title="Clear all values…", fSize=13
	Button t1_extrap, pos={16.00, 494.00}, size={432.00, 30.00}, proc=ButtonProc_bias_extrap_VP, title="Plot \\f02E\\f00\\Bcut-off\\M, \\f02E\\f00\\BVBM\\M, IP vs bias → IP(0 V)", fSize=15
	SetVariable t1_ip0, pos={16.00, 532.00}, size={210.00, 22.00}, title="IP (0 V) / eV:", fSize=14
	SetVariable t1_ip0, format="%.3f", limits={-Inf, Inf, 0}, noedit=1, value=root:Macro_VP:IP0_UPS
	SetVariable t1_ip0err, pos={238.00, 532.00}, size={210.00, 22.00}, title="± σ / eV:", fSize=14
	SetVariable t1_ip0err, format="%.3f", limits={-Inf, Inf, 0}, noedit=1, value=root:Macro_VP:IP0_UPS_sigma

	// ③ Left: LEET → vacuum level. Right: LEIPS → EA.
	Button t2_load, pos={16.00, 36.00}, size={420.00, 30.00}, proc=ButtonProc_LEIPS_load, title="Load LEET, LEET(der), LEIPS  (+Shift: LEIPS only)", fSize=14
	TitleBox t2_leethead, pos={16.00, 74.00}, frame=0, fSize=14, title="\\f01① LEET: vacuum level"
	TitleBox t2_leipshead, pos={236.00, 74.00}, frame=0, fSize=14, title="\\f01② LEIPS: EA"
	PopupMenu t2_bandpass, pos={16.00, 164.00}, size={200.00, 23.00}, proc=PopMenuProc_bandpass_VP, title="Bandpass:", fSize=14
	PopupMenu t2_bandpass, mode=(NumVarOrDefault("root:Macro_VP:type_bandpass_filter", 1)), value=#"\"1_4.77 eV;2_4.43 eV;3_4.35 eV;4_3.65 eV;5_4.88 eV;6_5.79 eV;7_3.70 eV\""
	TitleBox t2_peaknote, pos={16.00, 98.00}, frame=0, fSize=11, title="Cursors (A, B) around the peak"
	Button t2_fit, pos={16.00, 116.00}, size={200.00, 30.00}, proc=ButtonProc_fitting_EpeakofLEETder_VP, title="Fit \\f02E\\f00\\Bpeak\\M of LEET(der)", fSize=14
	SetVariable t2_epeak, pos={16.00, 205.00}, size={200.00, 22.00}, title="\\f02E\\f00\\Bpeak\\M (V):", fSize=14
	SetVariable t2_epeak, limits={-Inf, Inf, 0}, value=root:Macro_VP:W_coef_Epeak_LEET_der[2]
	SetVariable t2_evac, pos={16.00, 231.00}, size={200.00, 22.00}, title="\\f02E\\f00\\Bvac.\\M (V):", fSize=14
	SetVariable t2_evac, limits={-Inf, Inf, 0}, value=root:Macro_VP:Evac_LEET_der
	Button t2_drawevac, pos={16.00, 271.00}, size={200.00, 30.00}, proc=ButtonProc_draw_Evac_VP, title="Draw the line of \\f02E\\f00\\Bvac.\\M", fSize=14
	SetVariable t2_order, pos={236.00, 98.00}, size={200.00, 22.00}, title="Order of LEIPS trace:", fSize=13
	SetVariable t2_order, value=root:Macro_VP:No_of_LEIPS_wave
	Button t2_convert, pos={236.00, 126.00}, size={200.00, 30.00}, proc=ButtonProc_convert_Evac_VP, title="Convert \\f02V\\f00\\Bbias\\M → \\f02E\\f00\\Bvac.\\M", fSize=14
	PopupMenu t2_graph, pos={236.00, 172.00}, size={200.00, 20.00}, proc=VP_TabGraphPopProc, fSize=12, title="Graph:"
	PopupMenu t2_graph, mode=1, popvalue="(none)", value=#"VP_GraphMenuList()"
	Button t2_cursor, pos={236.00, 210.00}, size={200.00, 24.00}, proc=ButtonProc_for_LEIPS_fitting, title="Put cursors A–D", fSize=13
	Button t2_cbm, pos={236.00, 254.00}, size={200.00, 30.00}, proc=ButtonProc_1_VP, title="CBM edge", fSize=15
	Button t2_bg, pos={236.00, 304.00}, size={200.00, 30.00}, proc=ButtonProc_REELS_BG_VP, title="BG(LEIPS)", fSize=15
	Button t2_calc, pos={236.00, 354.00}, size={200.00, 30.00}, proc=ButtonProc_calcEA_VP, title="Calculate EA", fSize=16
	SetVariable t2_ea, pos={236.00, 392.00}, size={200.00, 22.00}, title="EA (eV):", fSize=14
	SetVariable t2_ea, format="%.3f", limits={-Inf, Inf, 0}, value=root:Macro_VP:EA_LEIPS

	// ④ Combined UPS-LEIPS energy diagram; fields and adjustments update the graph live.
	Button t3_fill, pos={16.00, 34.00}, size={420.00, 26.00}, proc=ButtonProc_fill_UPSLEIPS_VP, title="Fill from results now: VBM (①), IP (0 V) (②), EA (③)", fSize=13
	CheckBox t3_auto, pos={16.00, 66.00}, size={300.00, 16.00}, proc=VP_UPSLEIPSAutoProc, title="Update the fields automatically from results", fSize=12
	CheckBox t3_auto, variable=root:Macro_VP:UL_autofill
	SetVariable t3_vbm, pos={16.00, 88.00}, size={250.00, 22.00}, proc=VP_UPSLEIPSParamProc, title="\\f02E\\f00\\BF\\M − \\f02E\\f00\\BVBM\\M (eV):", fSize=14
	SetVariable t3_vbm, limits={-Inf, Inf, 0.01}, value=root:Macro_VP:EF_minus_EVBM_UPSLEIPS
	SetVariable t3_ip, pos={16.00, 114.00}, size={250.00, 22.00}, proc=VP_UPSLEIPSParamProc, title="IP (eV):", fSize=14
	SetVariable t3_ip, limits={-Inf, Inf, 0.01}, value=root:Macro_VP:IP_UPSLEIPS
	SetVariable t3_ea, pos={16.00, 140.00}, size={250.00, 22.00}, proc=VP_UPSLEIPSParamProc, title="EA (eV):", fSize=14
	SetVariable t3_ea, limits={-Inf, Inf, 0.01}, value=root:Macro_VP:EA_UPSLEIPS
	TitleBox t3_step1, pos={16.00, 172.00}, size={420.00, 22.00}, frame=0, fSize=16, fixedSize=1, variable=root:Macro_VP:UL_step1
	TitleBox t3_step2, pos={16.00, 198.00}, size={420.00, 22.00}, frame=0, fSize=16, fixedSize=1, variable=root:Macro_VP:UL_step2
	Button t3_create, pos={16.00, 228.00}, size={260.00, 30.00}, proc=ButtonProc_create_UPSLEIPS_VP, title="Create UPS-LEIPS graph", fSize=15
	TitleBox t3_head, pos={16.00, 270.00}, frame=0, fSize=14, title="\\f01Adjust the UPS–LEIPS graph"
	TitleBox t3_target, pos={16.00, 292.00}, size={290.00, 18.00}, frame=0, fSize=12, fixedSize=1, variable=root:Macro_VP:UPSLEIPS_status
	Button t3_usetop, pos={316.00, 288.00}, size={120.00, 22.00}, proc=ButtonProc_target_UPSLEIPS_VP, title="Use top graph", fSize=12
	SetVariable t3_upsoff, pos={16.00, 320.00}, size={200.00, 20.00}, proc=VP_UPSLEIPSViewProc, title="UPS Y offset:", fSize=12
	SetVariable t3_upsoff, limits={-Inf, Inf, 1}, value=root:Macro_VP:UL_UPS_yoff
	Slider t3_upsoff_sl, pos={226.00, 322.00}, size={210.00, 16.00}, proc=VP_UPSLEIPSSliderProc, vert=0, side=0, ticks=0
	Slider t3_upsoff_sl, limits={-1, 1, 0}, variable=root:Macro_VP:UL_UPS_yoff
	SetVariable t3_upsmul, pos={16.00, 346.00}, size={200.00, 20.00}, proc=VP_UPSLEIPSViewProc, title="UPS Y ×:", fSize=12
	SetVariable t3_upsmul, limits={0, Inf, 0.05}, value=root:Macro_VP:UL_UPS_ymul
	Slider t3_upsmul_sl, pos={226.00, 348.00}, size={210.00, 16.00}, proc=VP_UPSLEIPSSliderProc, vert=0, side=0, ticks=0
	Slider t3_upsmul_sl, limits={0.05, 5, 0}, variable=root:Macro_VP:UL_UPS_ymul
	SetVariable t3_leipsoff, pos={16.00, 378.00}, size={200.00, 20.00}, proc=VP_UPSLEIPSViewProc, title="LEIPS Y offset:", fSize=12
	SetVariable t3_leipsoff, limits={-Inf, Inf, 1}, value=root:Macro_VP:UL_LEIPS_yoff
	Slider t3_leipsoff_sl, pos={226.00, 380.00}, size={210.00, 16.00}, proc=VP_UPSLEIPSSliderProc, vert=0, side=0, ticks=0
	Slider t3_leipsoff_sl, limits={-1, 1, 0}, variable=root:Macro_VP:UL_LEIPS_yoff
	SetVariable t3_leipsmul, pos={16.00, 404.00}, size={200.00, 20.00}, proc=VP_UPSLEIPSViewProc, title="LEIPS Y ×:", fSize=12
	SetVariable t3_leipsmul, limits={0, Inf, 0.05}, value=root:Macro_VP:UL_LEIPS_ymul
	Slider t3_leipsmul_sl, pos={226.00, 406.00}, size={210.00, 16.00}, proc=VP_UPSLEIPSSliderProc, vert=0, side=0, ticks=0
	Slider t3_leipsmul_sl, limits={0.05, 5, 0}, variable=root:Macro_VP:UL_LEIPS_ymul
	SetVariable t3_xleft, pos={16.00, 436.00}, size={200.00, 20.00}, proc=VP_UPSLEIPSViewProc, title="X left end (eV):", fSize=12
	SetVariable t3_xleft, limits={-Inf, Inf, 0.5}, value=root:Macro_VP:UL_xleft
	Slider t3_xleft_sl, pos={226.00, 438.00}, size={210.00, 16.00}, proc=VP_UPSLEIPSSliderProc, vert=0, side=0, ticks=0
	Slider t3_xleft_sl, limits={-20, 20, 0}, variable=root:Macro_VP:UL_xleft
	SetVariable t3_xright, pos={16.00, 462.00}, size={200.00, 20.00}, proc=VP_UPSLEIPSViewProc, title="X right end (eV):", fSize=12
	SetVariable t3_xright, limits={-Inf, Inf, 0.5}, value=root:Macro_VP:UL_xright
	Slider t3_xright_sl, pos={226.00, 464.00}, size={210.00, 16.00}, proc=VP_UPSLEIPSSliderProc, vert=0, side=0, ticks=0
	Slider t3_xright_sl, limits={-20, 20, 0}, variable=root:Macro_VP:UL_xright
	Button t3_resety, pos={16.00, 494.00}, size={135.00, 24.00}, proc=ButtonProc_reset_UPSLEIPS_VP, title="Reset Y", fSize=13, userdata(which)="1"
	Button t3_resetx, pos={159.00, 494.00}, size={135.00, 24.00}, proc=ButtonProc_reset_UPSLEIPS_VP, title="Reset X", fSize=13, userdata(which)="2"
	Button t3_resetall, pos={301.00, 494.00}, size={135.00, 24.00}, proc=ButtonProc_reset_UPSLEIPS_VP, title="Reset all", fSize=13, userdata(which)="3"

	// REELS: ① Load → ② E_loss axis → ③ Onset → ④ BG → ⑤ Band gap
	Button t4_load, pos={16.00, 36.00}, size={200.00, 28.00}, proc=ButtonProc_3_VP, title="① Load (*.csv)", fSize=14
	Button t4_style, pos={16.00, 82.00}, size={200.00, 28.00}, proc=ButtonProc_for_REELS_style, title="② E\\Bloss\\M axis (+Shift: KE)", fSize=14
	PopupMenu t4_graph, pos={16.00, 128.00}, size={420.00, 20.00}, proc=VP_TabGraphPopProc, fSize=12, title="REELS graph:"
	PopupMenu t4_graph, mode=1, popvalue="(none)", value=#"VP_GraphMenuList()"
	Button t4_cursor, pos={16.00, 156.00}, size={200.00, 24.00}, proc=ButtonProc_forREELS_cursor, title="Put cursors A–D", fSize=13
	Button t4_edge, pos={16.00, 200.00}, size={200.00, 28.00}, proc=ButtonProc_REELS_edge_VP, title="③ Onset edge", fSize=14
	Button t4_bg, pos={16.00, 248.00}, size={200.00, 28.00}, proc=ButtonProc_REELS_bg_label_VP, title="④ BG (+Shift: flat)", fSize=14
	Button t4_calc, pos={16.00, 294.00}, size={200.00, 28.00}, proc=ButtonProc_for_REELS_fitting, title="⑤ Band gap", fSize=15
	SetVariable t4_eg, pos={16.00, 330.00}, size={200.00, 22.00}, title="\\f02E\\f00\\Bg\\M (eV):", fSize=14
	SetVariable t4_eg, format="%.3f", limits={-Inf, Inf, 0}, value=root:Macro_VP:Eg_REELS

	// Always visible: sample name and graph helpers for the top graph
	SetVariable setvar_sample_name_UPS_analysis_VP, pos={10.00, 586.00}, size={280.00, 20.00}, proc=SetVarProc_UPS_analysis_VP, title="Sample name:"
	SetVariable setvar_sample_name_UPS_analysis_VP, fSize=12, limits={-Inf, Inf, 0}, value=root:Macro_VP:UPS_analysis:sample_name
	CheckBox vp_live, pos={300.00, 588.00}, size={150.00, 16.00}, proc=VP_LiveFitProc, title="Live fit on cursor move", fSize=12
	CheckBox vp_live, variable=root:Macro_VP:UPS_live_fit
	Button button4, pos={10.00, 612.00}, size={240.00, 26.00}, proc=ButtonProc_4_VP, title="Graph style (+Shift: hide Y axis)", fSize=13
	Button button6, pos={256.00, 612.00}, size={94.00, 26.00}, proc=ButtonProc_6_VP, title="X exp (1%)", fSize=13
	Button button5, pos={356.00, 612.00}, size={94.00, 26.00}, proc=ButtonProc_5_VP, title="Y exp (1%)", fSize=13
	VP_ShowPanelTab(WinName(0, 64), NumVarOrDefault("root:Macro_VP:VP_panel_tab", 0))
EndMacro

Function ButtonProc_3_VP(string ctrlName) : ButtonControl

	Execute("XPSload_VP()")
End

Function ButtonProc_4_VP(string ctrlName) : ButtonControl

	if(strlen(WinName(0, 1)) == 0)
		Abort "Open a graph window first."
	endif
	graphstyle_VP()
	variable keys = GetKeyState(0)
	if(keys & 4)
		ModifyGraph noLabel(left)=1
		ModifyGraph margin(left)=31
	endif
End

Function ButtonProc_5_VP(string ctrlName) : ButtonControl

	string graph = WinName(0, 1)
	if(strlen(graph) == 0)
		Abort "Open a graph window first."
	endif
	GetAxis/W=$graph/Q left
	if(V_flag)
		return 0
	endif
	variable Ymin   = V_min
	variable Ymax   = V_max
	variable Ywidth = Ymax - Ymin
	Ymin = V_min - Ywidth * 0.01
	Ymax = V_max + Ywidth * 0.01
	VP_SetAxisRange(graph, "left", Ymin, Ymax)
End

Function ButtonProc_6_VP(string ctrlName) : ButtonControl

	string graph = WinName(0, 1)
	if(strlen(graph) == 0)
		Abort "Open a graph window first."
	endif
	GetAxis/W=$graph/Q bottom
	if(V_flag)
		return 0
	endif
	variable Ymin   = V_min
	variable Ymax   = V_max
	variable Ywidth = Ymax - Ymin
	Ymin = V_min - Ywidth * 0.01
	Ymax = V_max + Ywidth * 0.01
	VP_SetAxisRange(graph, "bottom", Ymin, Ymax)
End

Function ButtonProc_IP_VP(string ctrlName) : ButtonControl

	calc_IP_VP()
End

Function extract_values_VP()

	string graph = stringfromlist(0, winlist("*", ";", "win:1"))
	if(strlen(graph) == 0)
		Abort "Open a spectrum graph first."
	endif
	string text1   = WinRecreation(graph, 0)
	string pattern = "= ([+-]?[[:digit:].]+(?:[eE][+-]?[[:digit:]]+)?) eV"

	string text_label_VBM = grepList(text1, "label_VBM", 0, "\r")

	string VBM_VP  = ""
	string Ecutoff = ""
	string IP      = ""
	SplitString/E=(pattern) text_label_VBM, VBM_VP
	print "VBM: " + VBM_VP + " eV"

	string text_label_cutoff = grepList(text1, "label_Ecutoff", 0, "\r")
	SplitString/E=(pattern) text_label_cutoff, Ecutoff
	print "Ecut-off: " + Ecutoff + " eV"

	string text_label_IP = grepList(text1, "label_IP", 0, "\r")
	SplitString/E=(pattern) text_label_IP, IP
	print "IP: " + IP + " eV"

	if(cmpstr(Ecutoff, "") == 0)
		PutScrapText VBM_VP
	else
		PutScrapText VBM_VP + "," + Ecutoff + "," + IP
	endif
End

Function ButtonProc_extract_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	extract_values_VP()
End

Function graph_style_LEET_VP()

	graphstyle_VP()
	SetAxis/A bottom
	Label bottom, "\\Z16\\f01Applied Bias\\f03 V\\f01\\Bbias\\f01\\M\\Z16 / V"
	ModifyGraph manTick(bottom)={0, 1, 0, 0}, manMinor(bottom)={1, 50}
End

Function count_word(string object_string, string match_char)

	variable i                 = 0
	variable num_of_match_char = 0
	do
		if(cmpstr(object_string[i], match_char) == 0)
			num_of_match_char++
		endif
		i++
	while(cmpstr(object_string[i], "") != 0)

	return num_of_match_char
End

Function format_filename_VP(string &Filename)

	Filename = ParseFilePath(0, Filename, ":", 1, 0)
	variable num_of_period = count_word(Filename, ".")

	if(num_of_period > 1)
		Filename = replaceString(".", Filename, "_", 1, num_of_period - 1)
	endif
	Filename = replaceString("-", Filename, "", 1, Inf)
	Filename = replaceString(" ", Filename, "_", 1, Inf)
	Filename = replaceString("(", Filename, "_", 1, Inf)
	Filename = replaceString(")", Filename, "_", 1, Inf)
	Filename = ParseFilePath(0, Filename, ".", 0, 0)
	Filename = replaceString("__", Filename, "_", 1, Inf)
	if(strlen(Filename) > 0)
		if(GrepString(Filename[0], "[0-9]"))
			Filename = "a" + Filename
		endif
		Filename = CleanupName(Filename, 0)
	endif

End

Function LEIPS_LEET_load_VP(variable is_LEET_der)

	VP_LoadSpectrumCSV(is_LEET_der)
End

Function get_last_wave_ref_for_VP(WAVE &wave_last_Y_wave, WAVE &wave_last_X_wave)

	string   trace_list      = traceNameList("", ";", 1)
	variable num_of_wave     = itemsinlist(trace_list)
	string   last_trace_name = stringfromlist(num_of_wave - 1, trace_list)

	WAVE wave_last_Y_wave = TraceNameToWaveRef("", last_trace_name)

	WAVE wave_last_X_wave = XWaveRefFromTrace("", last_trace_name)
End

Function Load_LEET_LEET_der_LEIPS()

	//load LEET spectrum
	LEIPS_LEET_load_VP(0)
	WAVE/Z X_wave_LEET
	WAVE/Z Y_wave_LEET
	get_last_wave_ref_for_VP(Y_wave_LEET, X_wave_LEET)

	//load LEET_der spectrum
	LEIPS_LEET_load_VP(1)
	WAVE/Z X_wave_LEET_der
	WAVE/Z Y_wave_LEET_der
	get_last_wave_ref_for_VP(Y_wave_LEET_der, X_wave_LEET_der)

	//load LEIPS spectrum
	LEIPS_LEET_load_VP(0)
	WAVE/Z X_wave_LEIPS
	WAVE/Z Y_wave_LEIPS
	get_last_wave_ref_for_VP(Y_wave_LEIPS, X_wave_LEIPS)

	STRUCT Rect slot
	VP_GraphSlot(0, 2, slot)
	Display/W=(slot.left, slot.top, slot.right, slot.bottom)
	appendtograph Y_wave_LEET vs X_wave_LEET
	appendtograph Y_wave_LEET_der vs X_wave_LEET_der
	appendtograph/R Y_wave_LEIPS vs X_wave_LEIPS
	graph_style_LEET_LEETder_LEIPS()
	// Live fit in tab ③ uses the Gaussian LEET(der) fit on this graph.
	SetWindow kwTopWin, userdata(VP_role)="LEET"

	variable left_max  = wavemax(Y_wave_LEET)
	variable left_max2 = wavemax(Y_wave_LEET_der)
	if(left_max <= left_max2)
		left_max = left_max2
	endif
	SetAxis left, *, left_max * 1.2

	variable right_max = wavemax(Y_wave_LEIPS)
	SetAxis right, *, right_max * 1.2

	variable index_Y_max = VP_PeakIndex(Y_wave_LEET_der)
	Cursor/P A, $(stringfromlist(1, tracenameList("", ";", 1 + 4))), VP_ClampPoint(index_Y_max - 7, numpnts(Y_wave_LEET_der))
	Cursor/P B, $(stringfromlist(1, tracenameList("", ";", 1 + 4))), VP_ClampPoint(index_Y_max + 7, numpnts(Y_wave_LEET_der))
	VP_UpdateLiveHooks()

End

Function get_index_from_value(WAVE wave_data, variable search_value)

	variable index        = 0
	variable num_of_index = numpnts(wave_data)
	for(index = 0; index < num_of_index; index++)

		if(wave_data[index] == search_value)
			return index
		endif

	endfor

	return -1

End

Function ButtonProc_LEIPS_load(string ctrlName) : ButtonControl

	variable keys = GetKeyState(0)

	if(keys & 4)
		XPSload1_VP()
		graph_style_LEET_VP()
	else
		Load_LEET_LEET_der_LEIPS()

	endif
End

Function graph_style_LEET_LEETder_LEIPS()

	graph_style_LEET_VP()
	ModifyGraph rgb[0]=(2, 39321, 1), rgb[1]=(1, 16019, 65535), rgb[2]=(65535, 0, 0)
	ModifyGraph expand=1
	Label right, "\\Z16\\f01\n Intensity / a.u. "
	ModifyGraph margin(right)=60
	TextBox/C/N=text_LEIPS/F=0/A=LC/X=80.00/Y=41.00 "\\K(65535,0,0)LEIPS"
	TextBox/C/N=text_LEET/F=0/A=LC/X=40.00/Y=41.00 "\\K(2,39321,1)LEET"
	TextBox/C/N=text_LEET_der/F=0/A=LC/X=3.00/Y=41.00 "\\K(1,16019,65535)LEET(der)"
End

// quiet=1 (live fit) returns -1 instead of an Abort dialog when the fit cannot run.
Function fitgauss_forEvac_VP([variable quiet])

	quiet = !ParamIsDefault(quiet) && quiet
	variable p1, p2
	if(VP_ValidateCursors("A", "B", 5, p1, p2) < 0)
		if(quiet)
			return -1
		endif
		Abort "LEET peak fit requires five finite points on the same source Y/X trace."
	endif
	WAVE   source  = CsrWaveRef(A)
	WAVE/Z sourceX = CsrXWaveRef(A)
	if(cmpstr(StringByKey("VP_output", note(source), "=", ";"), "fit_curve") == 0)
		if(quiet)
			return -1
		endif
		Abort "The cursors are on a fit curve. Put them on the measured LEET(der) spectrum."
	endif
	Make/FREE/D/N=4 coefficients
	variable V_fitError      = 0
	variable V_fitQuitReason = 0
	if(WaveExists(sourceX))
		CurveFit/Q/N gauss, kwCWave=coefficients, source[p1, p2]/X=sourceX
	else
		CurveFit/Q/N gauss, kwCWave=coefficients, source[p1, p2]
	endif
	if(V_fitError || V_fitQuitReason || numtype(coefficients[0]) || numtype(coefficients[1]) || numtype(coefficients[2]) || numtype(coefficients[3]) || coefficients[3] == 0)
		if(quiet)
			return -1
		endif
		Abort "LEET peak fit failed. Existing Evac and coefficients were preserved."
	endif
	Duplicate/O coefficients, root:Macro_VP:W_coef_Epeak_LEET_der
	WAVE stored = root:Macro_VP:W_coef_Epeak_LEET_der
	Note/K stored, "VP_source=" + GetWavesDataFolder(source, 2) + ";VP_kind=LEET_peak;"
	DFREF    folder  = GetWavesDataFolderDFR(source)
	string   fitname = CleanupName("fit_" + NameOfWave(source), 0)
	variable xmin    = pnt2x(source, p1)
	variable xmax    = pnt2x(source, p2)
	if(WaveExists(sourceX))
		xmin = min(sourceX[p1], sourceX[p2])
		xmax = max(sourceX[p1], sourceX[p2])
	endif
	Make/D/O/N=200 folder:$fitname
	WAVE fit = folder:$fitname
	SetScale/I x, xmin, xmax, "", fit
	fit = coefficients[0] + coefficients[1] * exp(-((x - coefficients[2]) / coefficients[3])^2)
	Note/K fit, "VP_source=" + GetWavesDataFolder(source, 2) + ";VP_kind=LEET_peak;VP_output=fit_curve;"
	string graph    = WinName(0, 1)
	string fitTrace = VP_TraceOfWave(graph, fit)
	if(strlen(fitTrace) == 0)
		AppendToGraph/W=$graph fit
		fitTrace = VP_TraceOfWave(graph, fit)
	endif
	if(strlen(fitTrace))
		ModifyGraph/W=$graph rgb($fitTrace)=(65535, 0, 0), hideTrace($fitTrace)=0
	endif
	SetWindow $graph, hook(VP_snap)=VP_CursorSnapHook
	Calc_Evac_VP()
	return 0
End

Function ButtonProc_fitting_EpeakofLEETder_VP(string ctrlName) : ButtonControl

	fitgauss_forEvac_VP()
End

Function Calc_Evac_VP()

	NVAR type_bandpass = root:Macro_VP:type_bandpass_filter
	WAVE W_coef        = root:Macro_VP:W_coef_Epeak_LEET_der
	NVAR Evac_LEET_der = root:Macro_VP:Evac_LEET_der
	if(numpnts(W_coef) < 3 || numtype(W_coef[2]))
		Abort "A valid LEET peak fit is required."
	endif
	Evac_LEET_der = get_energy_of_bandpassfilter(type_bandpass) + W_coef[2]
	variable/G root:Macro_VP:VP_Evac_valid  = 1
	string/G   root:Macro_VP:VP_Evac_source = StringByKey("VP_source", note(W_coef), "=", ";")
End

Function get_energy_of_bandpassfilter(variable type)

	switch(type) // numeric switch
		case 1: // execute if case matches expression
			return 4.77
		case 2: // execute if case matches expression
			return 4.43
		case 3: // execute if case matches expression
			return 4.35
		case 4: // execute if case matches expression
			return 3.65
		case 5: // execute if case matches expression
			return 4.88
		case 6: // execute if case matches expression
			return 5.79
		case 7: // execute if case matches expression
			return 3.70
		default:
			return -1
	endswitch

End

Function PopMenuProc_bandpass_VP(string ctrlName, variable popNum, string popStr) : PopupMenuControl

	NVAR type_bandpass = root:Macro_VP:type_bandpass_filter
	type_bandpass = popNum
	WAVE/Z W_coef = root:Macro_VP:W_coef_Epeak_LEET_der
	if(WaveExists(W_coef) && numpnts(W_coef) >= 3 && numtype(W_coef[2]) == 0)
		Calc_Evac_VP()
	endif
End

Function ButtonProc_draw_Evac_VP(string ctrlName) : ButtonControl

	draw_line_Evac_VP()
End

Function draw_line_Evac_VP()

	NVAR   type_bandpass        = root:Macro_VP:type_bandpass_filter
	NVAR   Evac_LEET_der        = root:Macro_VP:Evac_LEET_der
	WAVE/Z W_coef               = root:Macro_VP:W_coef_Epeak_LEET_der
	string name_of_targetwindow = stringfromlist(0, winlist("*", ";", "win:1"))
	if(strlen(name_of_targetwindow) == 0)
		Abort "Open the LEET graph first."
	endif
	if(!WaveExists(W_coef) || numpnts(W_coef) < 3 || numtype(W_coef[2]) || numtype(Evac_LEET_der))
		Abort "Fit E_peak of LEET(der) before drawing E_vac."
	endif
	WAVE/Z csrA = CsrWaveRef(A, name_of_targetwindow)
	if(!WaveExists(csrA))
		Abort "Place cursor A on the LEET(der) trace before drawing E_vac."
	endif

	variable Y_max  = wavemax(csrA) * 2
	variable X_min  = W_coef[2]
	variable X_max  = Evac_LEET_der
	string   traces = TraceNameList(name_of_targetwindow, ";", 1)
	variable hidFit = 0
	variable ti
	for(ti = 0; ti < ItemsInList(traces); ti += 1)
		string tr = StringFromList(ti, traces)
		WAVE/Z tw = TraceNameToWaveRef(name_of_targetwindow, tr)
		if(WaveExists(tw) && cmpstr(StringByKey("VP_kind", note(tw), "=", ";"), "LEET_peak") == 0)
			ModifyGraph/W=$(name_of_targetwindow) hideTrace($tr)=1
			hidFit = 1
		endif
	endfor
	if(!hidFit && ItemsInList(traces) > 3)
		ModifyGraph/W=$(name_of_targetwindow) hideTrace[3]=1
	endif
	DrawAction/W=$(name_of_targetwindow) delete
	// Drawing needs no tool palette; showing it shifted the window sideways.

	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, dash=3
	DrawLine/W=$(name_of_targetwindow) X_max, 0.17, X_max, 1

	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, dash=3
	DrawLine/W=$(name_of_targetwindow) X_min, 0.17, X_min, 1

	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, textyjust=1, textrot=-90, fsize=11

	string text_for_Evac = "  Vacuum level (" + num2str_for_VP(round(Evac_LEET_der * 100) * 0.01, "%.2f") + " eV)"
	text_for_Evac = ReplaceString("-", text_for_Evac, "−")
	DrawText/W=$(name_of_targetwindow) X_max, 0.5, text_for_Evac

	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=left, arrow=1; DelayUpdate
	DrawLine/W=$(name_of_targetwindow) X_min, Y_max * 0.85 / 2, X_max, Y_max * 0.85 / 2

	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=left, textxjust=1
	DrawText/W=$(name_of_targetwindow) (X_min + X_max) / 2, Y_max * 0.85 / 2, "+" + num2str_for_VP(get_energy_of_bandpassfilter(type_bandpass), "%.2f") + " eV"

	variable X_graph_max  = get_max_value_of_axis(0)
	variable X_graph_max2 = Evac_LEET_der + 0.5
	if(X_graph_max > X_graph_max2)
		SetAxis/W=$(name_of_targetwindow) bottom, *, X_graph_max
	else
		SetAxis/W=$(name_of_targetwindow) bottom, *, X_graph_max2
	endif
End

Function convert_Vbias_to_Evac_and_draw_graph(variable order_of_waves)

	NVAR Evac_LEET_der = root:Macro_VP:Evac_LEET_der
	if(numtype(Evac_LEET_der))
		Abort "A finite E_vac value is required before converting V_bias to E_vac."
	endif
	if(strlen(WinName(0, 1)) == 0)
		Abort "Open the LEIPS spectrum graph first."
	endif
	string traces = traceNameList("", ";", 1 + 4)
	if(order_of_waves < 0 || order_of_waves >= ItemsInList(traces))
		Abort "Selected LEIPS trace order is out of range for the top graph."
	endif
	string name_of_Yaxis = StringFromList(order_of_waves, traces, ";")

	WAVE/Z wave_Y_axis = TraceNameToWaveRef("", name_of_Yaxis)
	if(!WaveExists(wave_Y_axis))
		Abort "Selected LEIPS trace could not be found on the top graph."
	endif

	WAVE/Z wave_X_axis = XWaveRefFromTrace("", name_of_Yaxis)
	if(!WaveExists(wave_X_axis))
		Abort "Selected spectrum has no explicit X wave."
	endif
	DFREF  xFolder               = GetWavesDataFolderDFR(wave_X_axis)
	string name_of_X_axis_vsEvac = VP_SuffixedName(NameOfWave(wave_X_axis), "_vsEvac")
	duplicate/O wave_X_axis, xFolder:$name_of_X_axis_vsEvac

	WAVE wave_of_X_axis_vsEvac = xFolder:$name_of_X_axis_vsEvac

	wave_of_X_axis_vsEvac *= -1
	wave_of_X_axis_vsEvac += Evac_LEET_der

	STRUCT Rect graph_pos
	VP_GraphSlot(3, 1, graph_pos)

	Display/W=(graph_pos.left, graph_pos.top, graph_pos.right, graph_pos.bottom) wave_Y_axis vs wave_of_X_axis_vsEvac
	graph_style_LEET_VP()
	Label bottom, "\\Z16\\f01Energy from \\f03E\\B\\Z16\\f01vac.\\M\\Z16\\f01 / eV"
	SetAxis/A/R bottom
	TextBox/C/N=text0/F=0/A=LC/X=3.00/Y=40.00 "\\f01LEIPS"
	SetWindow kwTopWin, userdata(VP_role)="LEIPS"
End

Function get_max_value_of_axis(variable typ)

	variable V_max  = 0
	variable V_Flag = 0
	variable V_min  = 0

	variable max_value = 0

	if(typ == 1)
		getaxis/Q left

	elseif(typ == 2)
		getaxis/Q right
	else
		getaxis/Q bottom
	endif

	return V_max
End

Function hide_Yaxis_forLEET_LEIPS()

	ModifyGraph noLabel(left)=1, noLabel(right)=1
	ModifyGraph margin(left)=28, margin(right)=28
End

Function ButtonProc_calcEA_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	calc_VBM_or_Ecutoff_or_EA(3)
	VP_LinkTopGraphIfNone(2)
End

// ============================================================
// UPS-LEIPS energy diagram
//
// The graph is created once from the VB graph and the LEIPS vs E_vac graph.
// Afterwards E_F − E_VBM, IP and EA only move the LEIPS trace and the
// annotations; the axis ranges are frozen at creation, and the trace
// offsets, multipliers and X range are set from tab ④.
// ============================================================

Function draw_UPSLEIPS_graph()

	NVAR EF_minus_EVBM_UPSLEIPS = root:Macro_VP:EF_minus_EVBM_UPSLEIPS
	NVAR IP_UPSLEIPS            = root:Macro_VP:IP_UPSLEIPS
	NVAR EA_UPSLEIPS            = root:Macro_VP:EA_UPSLEIPS
	if(numtype(EF_minus_EVBM_UPSLEIPS) || numtype(IP_UPSLEIPS) || numtype(EA_UPSLEIPS))
		Abort "Enter finite E_F - E_VBM, IP, and EA values before creating the UPS-LEIPS graph."
	endif
	variable value_of_shift = EF_minus_EVBM_UPSLEIPS - IP_UPSLEIPS

	// Graphs linked in tabs ① and ③; without both links, the last two clicked graphs.
	string name_of_graph_LEIPS = VP_TabGraph(2)
	string name_of_graph_VB    = VP_TabGraph(0)
	if(strlen(name_of_graph_LEIPS) == 0 || strlen(name_of_graph_VB) == 0)
		name_of_graph_LEIPS = stringfromlist(0, winlist("*", ";", "win:1"))
		name_of_graph_VB    = stringfromlist(1, winlist("*", ";", "win:1"))
	endif
	if(strlen(name_of_graph_LEIPS) == 0 || strlen(name_of_graph_VB) == 0)
		Abort "Link the VB graph (tab ①) and the LEIPS graph (tab ③), or click the VB graph and then the LEIPS vs. Evac graph."
	endif
	print name_of_graph_LEIPS; print name_of_graph_VB

	string Y_wave_name_VB = stringfromlist(0, traceNameList(name_of_graph_VB, ";", 1))
	WAVE/Z wave_Y_VB      = TraceNameToWaveRef(name_of_graph_VB, Y_wave_name_VB)
	WAVE/Z wave_X_VB      = XWaveRefFromTrace(name_of_graph_VB, Y_wave_name_VB)
	if(!WaveExists(wave_Y_VB))
		Abort "The VB graph has no spectrum trace."
	endif

	string Y_wave_name_LEIPS = stringfromlist(0, traceNameList(name_of_graph_LEIPS, ";", 1))
	WAVE/Z wave_Y_LEIPS      = TraceNameToWaveRef(name_of_graph_LEIPS, Y_wave_name_LEIPS)
	WAVE/Z wave_X_LEIPS      = XWaveRefFromTrace(name_of_graph_LEIPS, Y_wave_name_LEIPS)
	if(!WaveExists(wave_Y_LEIPS) || !WaveExists(wave_X_LEIPS))
		Abort "The LEIPS graph must have a trace with an explicit X wave."
	endif

	DFREF  leipsFolder = GetWavesDataFolderDFR(wave_X_LEIPS)
	string shiftedName = VP_SuffixedName(NameOfWave(wave_X_LEIPS), "_UPSLEIPS")
	Duplicate/O wave_X_LEIPS, leipsFolder:$shiftedName
	WAVE wave_X_UPSLEIPS = leipsFolder:$shiftedName
	wave_X_UPSLEIPS += value_of_shift

	string graph = UniqueName("UPSLEIPS", 6, 0)
	STRUCT Rect slot
	VP_GraphSlot(0, 3, slot)
	Display/N=$graph/W=(slot.left, slot.top, slot.left + 566, slot.top + 458)
	if(WaveExists(wave_X_VB))
		appendtograph wave_Y_VB vs wave_X_VB
	else
		appendtograph wave_Y_VB
	endif
	appendtograph/R wave_Y_LEIPS vs wave_X_UPSLEIPS
	string traces     = TraceNameList(graph, ";", 1)
	string upsTrace   = StringFromList(0, traces)
	string leipsTrace = StringFromList(1, traces)

	variable left_max = wavemax(wave_Y_VB)
	SetAxis left, *, left_max * 1.2
	variable right_max = wavemax(wave_Y_LEIPS)
	SetAxis right, *, right_max * 1.2

	ModifyGraph rgb($upsTrace)=(1, 16019, 65535)
	ModifyGraph rgb($leipsTrace)=(65535, 0, 0)
	graph_style_UPSLEIPS()
	// Freeze every axis at its first range so later changes never rescale the plot.
	DoUpdate/W=$graph
	VP_FreezeAxis(graph, "bottom")
	VP_FreezeAxis(graph, "left")
	VP_FreezeAxis(graph, "right")
	// SetWindow accepts one userdata keyword per command.
	SetWindow $graph, userdata(VP_UPSLEIPS)="1"
	SetWindow $graph, userdata(VP_upsTrace)=upsTrace
	SetWindow $graph, userdata(VP_leipsTrace)=leipsTrace
	SetWindow $graph, userdata(VP_leipsX)=GetWavesDataFolder(wave_X_LEIPS, 2)
	SetWindow $graph, userdata(VP_leipsXshift)=GetWavesDataFolder(wave_X_UPSLEIPS, 2)
	VP_SelectUPSLEIPSGraph(graph)
	VP_ResetUPSLEIPSView(3)
	VP_DrawUPSLEIPSLines(graph)
	return 0
End

// Fixes the axis at its current ends (orientation kept) and records them for reset.
Function VP_FreezeAxis(string graph, string axis)

	GetAxis/W=$graph/Q $axis
	if(V_flag)
		return -1
	endif
	VP_SetAxisRange(graph, axis, V_min, V_max)
	string ranges = ReplaceStringByKey(axis, GetUserData(graph, "", "VP_axes0"), num2str(V_min) + "," + num2str(V_max), "=", ";")
	SetWindow $graph, userdata(VP_axes0)=ranges
	return 0
End

Function graph_style_UPSLEIPS()

	graphstyle_VP()

	ModifyGraph tick(left)=3, tick(right)=3, noLabel(left)=1, noLabel(right)=1
	ModifyGraph margin(left)=28, margin(right)=28
	ModifyGraph expand=2
	ModifyGraph manTick(bottom)={0, 2, 0, 0}, manMinor(bottom)={1, 0}
	Label bottom, "\\Z16\\f01Energy relative to \\f03E\\f01\\BF\\M\\f01\\Z16 / eV"
	TextBox/C/N=text_LEIPS/F=0/A=LC/X=80.00/Y=41.00 "\\K(65535,0,0)LEIPS"
	TextBox/C/N=text_UPS/F=0/A=LC/X=3.00/Y=41.00 "\\K(1,16019,65535)UPS"
	SetAxis/R bottom, 10, *
End

Function draw_line_UPSLEIPS()

	VP_DrawUPSLEIPSLines(stringfromlist(0, winlist("*", ";", "win:1")))
End

// Vacuum level, VBM, CBM, IP, EA and Eg annotations, redrawn on ProgFront.
Function VP_DrawUPSLEIPSLines(string name_of_targetwindow)

	NVAR     EF_minus_EVBM_UPSLEIPS = root:Macro_VP:EF_minus_EVBM_UPSLEIPS
	NVAR     IP_UPSLEIPS            = root:Macro_VP:IP_UPSLEIPS
	NVAR     EA_UPSLEIPS            = root:Macro_VP:EA_UPSLEIPS
	variable Evac_UPS               = EF_minus_EVBM_UPSLEIPS - IP_UPSLEIPS
	variable EA_UPS                 = Evac_UPS + EA_UPSLEIPS

	if(WinType(name_of_targetwindow) != 1)
		return -1
	endif
	if(numtype(EF_minus_EVBM_UPSLEIPS) || numtype(IP_UPSLEIPS) || numtype(EA_UPSLEIPS))
		return -1
	endif
	SetDrawLayer/W=$(name_of_targetwindow)/K ProgFront

	//Evac
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, dash=3
	DrawLine/W=$(name_of_targetwindow) Evac_UPS, 0.15, Evac_UPS, 1
	//Evac_note
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, textyjust=1, textrot=-90, fsize=10
	string text_for_Evac = "Vacuum level (" + num2str_for_VP(round((Evac_UPS) * 100) * 0.01, "%.2f") + " eV)"
	text_for_Evac = ReplaceString("-", text_for_Evac, "−")
	DrawText/W=$(name_of_targetwindow) Evac_UPS, 0.6, text_for_Evac

	//VBM
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, dash=3
	DrawLine/W=$(name_of_targetwindow) EF_minus_EVBM_UPSLEIPS, 0.15, EF_minus_EVBM_UPSLEIPS, 1
	//VBM_note
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, textyjust=1, textrot=-90, fsize=11
	DrawText/W=$(name_of_targetwindow) EF_minus_EVBM_UPSLEIPS, 0.7, "VBM"

	//IP
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, arrow=1
	DrawLine/W=$(name_of_targetwindow) Evac_UPS, 0.18, EF_minus_EVBM_UPSLEIPS, 0.18
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, textxjust=1, fsize=11
	DrawText/W=$(name_of_targetwindow) (Evac_UPS + EF_minus_EVBM_UPSLEIPS) / 2, 0.17, "IP= " + num2str_for_VP(round(IP_UPSLEIPS * 100) * 0.01, "%.2f") + " eV"

	//CBM
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, dash=3
	DrawLine/W=$(name_of_targetwindow) EA_UPS, 0.35, EA_UPS, 1
	//CBM_note
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, textyjust=1, textxjust=2, textrot=-90, fsize=11
	DrawText/W=$(name_of_targetwindow) EA_UPS, 0.7, "CBM"

	//EA
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, arrow=1
	DrawLine/W=$(name_of_targetwindow) Evac_UPS, 0.35, EA_UPS, 0.35
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, textxjust=2, fsize=11
	DrawText/W=$(name_of_targetwindow) Evac_UPS, 0.34, "EA= " + num2str_for_VP(round(EA_UPSLEIPS * 100) * 0.01, "%.2f") + " eV "

	//bandgap
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, arrow=3
	DrawLine/W=$(name_of_targetwindow) EF_minus_EVBM_UPSLEIPS, 0.5, EA_UPS, 0.5
	SetDrawEnv/W=$(name_of_targetwindow) xcoord=bottom, ycoord=prel, textxjust=1, fsize=11
	DrawText/W=$(name_of_targetwindow) (EF_minus_EVBM_UPSLEIPS + EA_UPS) / 2, 0.49, "\\f02E\\B\\f00g\\M= " + num2str_for_VP(round((IP_UPSLEIPS - EA_UPSLEIPS) * 100) * 0.01, "%.2f") + " eV"
	SetDrawLayer/W=$(name_of_targetwindow) UserFront
	return 0
End

Function VP_InitUPSLEIPSGlobals()

	string names    = "UL_UPS_yoff;UL_UPS_ymul;UL_LEIPS_yoff;UL_LEIPS_ymul;UL_xleft;UL_xright;UL_autofill"
	string defaults = "0;1;0;1;NaN;NaN;1"
	variable i
	for(i = 0; i < ItemsInList(names); i += 1)
		NVAR/Z value = $("root:Macro_VP:" + StringFromList(i, names))
		if(!NVAR_Exists(value))
			variable/G $("root:Macro_VP:" + StringFromList(i, names)) = str2num(StringFromList(i, defaults))
		endif
	endfor
	SVAR/Z graph = root:Macro_VP:UPSLEIPS_graph
	if(!SVAR_Exists(graph))
		string/G root:Macro_VP:UPSLEIPS_graph = ""
	endif
	SVAR/Z status = root:Macro_VP:UPSLEIPS_status
	if(!SVAR_Exists(status))
		string/G root:Macro_VP:UPSLEIPS_status = "No UPS–LEIPS graph yet."
	endif
End

// The UPS-LEIPS graph that tab ④ controls, or "" if it is gone.
Function/S VP_CurrentUPSLEIPSGraph()

	SVAR/Z graph = root:Macro_VP:UPSLEIPS_graph
	if(!SVAR_Exists(graph) || WinType(graph) != 1)
		return ""
	endif
	if(cmpstr(GetUserData(graph, "", "VP_UPSLEIPS"), "1") != 0)
		return ""
	endif
	return graph
End

Function VP_SelectUPSLEIPSGraph(string graph)

	VP_InitUPSLEIPSGlobals()
	if(WinType(graph) != 1 || cmpstr(GetUserData(graph, "", "VP_UPSLEIPS"), "1") != 0)
		return -1
	endif
	string/G root:Macro_VP:UPSLEIPS_graph  = graph
	string/G root:Macro_VP:UPSLEIPS_status = "Target graph: " + graph
	// Controls show the offsets and X range of this graph.
	NVAR   uo   = root:Macro_VP:UL_UPS_yoff
	NVAR   um   = root:Macro_VP:UL_UPS_ymul
	NVAR   lo   = root:Macro_VP:UL_LEIPS_yoff
	NVAR   lm   = root:Macro_VP:UL_LEIPS_ymul
	NVAR   xl   = root:Macro_VP:UL_xleft
	NVAR   xr   = root:Macro_VP:UL_xright
	string view = GetUserData(graph, "", "VP_view")
	uo = VP_ViewValue(view, "uo", 0)
	um = VP_ViewValue(view, "um", 1)
	lo = VP_ViewValue(view, "lo", 0)
	lm = VP_ViewValue(view, "lm", 1)
	// The energy axis runs from high (left) to low (right). Graphs made by older
	// versions may have lost the reverse setting or been flipped by Autoscale Axes.
	DoUpdate/W=$graph
	GetAxis/W=$graph/Q bottom
	VP_SetAxisRange(graph, "bottom", max(V_min, V_max), min(V_min, V_max))
	GetAxis/W=$graph/Q bottom
	xl = V_min
	xr = V_max
	return 0
End

// "start,end" of an axis when the graph was created.
Function/S VP_InitialRange(string graph, string axis)

	return StringByKey(axis, GetUserData(graph, "", "VP_axes0"), "=", ";")
End

Function VP_ViewValue(string view, string key, variable fallback)

	variable value = NumberByKey(key, view, "=", ";")
	return numtype(value) ? fallback : value
End

// Recomputes the LEIPS energy axis and the annotations from E_F − E_VBM, IP and EA.
Function VP_UpdateUPSLEIPSGraph()

	string graph = VP_CurrentUPSLEIPSGraph()
	if(strlen(graph) == 0)
		return 0
	endif
	NVAR   vbm   = root:Macro_VP:EF_minus_EVBM_UPSLEIPS
	NVAR   ip    = root:Macro_VP:IP_UPSLEIPS
	WAVE/Z src   = $GetUserData(graph, "", "VP_leipsX")
	WAVE/Z moved = $GetUserData(graph, "", "VP_leipsXshift")
	if(WaveExists(src) && WaveExists(moved) && numpnts(src) == numpnts(moved) && numtype(vbm - ip) == 0)
		moved = src[p] + (vbm - ip)
	endif
	VP_DrawUPSLEIPSLines(graph)
	return 1
End

// Applies the Y offsets, Y multipliers and X range from the tab ④ controls.
Function VP_ApplyUPSLEIPSView()

	string graph = VP_CurrentUPSLEIPSGraph()
	if(strlen(graph) == 0)
		return 0
	endif
	NVAR   uo         = root:Macro_VP:UL_UPS_yoff
	NVAR   um         = root:Macro_VP:UL_UPS_ymul
	NVAR   lo         = root:Macro_VP:UL_LEIPS_yoff
	NVAR   lm         = root:Macro_VP:UL_LEIPS_ymul
	NVAR   xl         = root:Macro_VP:UL_xleft
	NVAR   xr         = root:Macro_VP:UL_xright
	string upsTrace   = GetUserData(graph, "", "VP_upsTrace")
	string leipsTrace = GetUserData(graph, "", "VP_leipsTrace")
	if(WhichListItem(upsTrace, TraceNameList(graph, ";", 1)) >= 0)
		ModifyGraph/W=$graph offset($upsTrace)={0, uo}, muloffset($upsTrace)={0, um}
	endif
	if(WhichListItem(leipsTrace, TraceNameList(graph, ";", 1)) >= 0)
		ModifyGraph/W=$graph offset($leipsTrace)={0, lo}, muloffset($leipsTrace)={0, lm}
	endif
	if(numtype(xl) == 0 && numtype(xr) == 0 && xl != xr)
		VP_SetAxisRange(graph, "bottom", xl, xr)
	endif
	SetWindow $graph, userdata(VP_view)="uo=" + num2str(uo) + ";um=" + num2str(um) + ";lo=" + num2str(lo) + ";lm=" + num2str(lm) + ";"
	return 1
End

// which: 1 = Y offsets and multipliers, 2 = X range at creation, 3 = both.
Function VP_ResetUPSLEIPSView(variable which)

	VP_InitUPSLEIPSGlobals()
	string graph = VP_CurrentUPSLEIPSGraph()
	if(which & 1)
		variable/G root:Macro_VP:UL_UPS_yoff   = 0
		variable/G root:Macro_VP:UL_UPS_ymul   = 1
		variable/G root:Macro_VP:UL_LEIPS_yoff = 0
		variable/G root:Macro_VP:UL_LEIPS_ymul = 1
	endif
	if((which & 2) && strlen(graph))
		string     range                   = VP_InitialRange(graph, "bottom")
		variable/G root:Macro_VP:UL_xleft  = str2num(StringFromList(0, range, ","))
		variable/G root:Macro_VP:UL_xright = str2num(StringFromList(1, range, ","))
	endif
	return VP_ApplyUPSLEIPSView()
End

// Tab ④ fields follow the results unless automatic update is switched off.
Function VP_AutoFillUPSLEIPS()

	NVAR/Z auto = root:Macro_VP:UL_autofill
	if(!NVAR_Exists(auto) || auto == 0)
		return 0
	endif
	NVAR/Z vbmUL = root:Macro_VP:EF_minus_EVBM_UPSLEIPS
	NVAR/Z ipUL  = root:Macro_VP:IP_UPSLEIPS
	NVAR/Z eaUL  = root:Macro_VP:EA_UPSLEIPS
	if(!NVAR_Exists(vbmUL) || !NVAR_Exists(ipUL) || !NVAR_Exists(eaUL))
		return 0
	endif
	if(VP_VBM0Ready())
		NVAR vbm0 = root:Macro_VP:VBM_0V
		vbmUL = vbm0
	endif
	NVAR/Z ip0     = root:Macro_VP:IP0_UPS
	NVAR/Z ipValid = root:Macro_VP:VP_IP0_valid
	if(NVAR_Exists(ip0) && NVAR_Exists(ipValid) && ipValid == 1 && numtype(ip0) == 0)
		ipUL = ip0
	endif
	NVAR/Z ea      = root:Macro_VP:EA_LEIPS
	NVAR/Z eaValid = root:Macro_VP:VP_EA_valid
	if(NVAR_Exists(ea) && NVAR_Exists(eaValid) && eaValid == 1 && numtype(ea) == 0)
		eaUL = ea
	endif
	VP_UpdateUPSLEIPSGraph()
	return 1
End

// Slider and number limits follow the axis ranges of the target graph.
Function VP_RefreshUPSLEIPSControls(string win)

	ControlInfo/W=$win t3_upsoff
	if(V_flag == 0)
		return 0
	endif
	string graph = VP_CurrentUPSLEIPSGraph()
	if(strlen(graph) == 0)
		string/G root:Macro_VP:UPSLEIPS_status = "No UPS–LEIPS graph yet."
		return 0
	endif
	VP_SetOffsetLimits(win, graph, "left", "t3_upsoff")
	VP_SetOffsetLimits(win, graph, "right", "t3_leipsoff")
	string   range = VP_InitialRange(graph, "bottom")
	variable x0    = str2num(StringFromList(0, range, ","))
	variable x1    = str2num(StringFromList(1, range, ","))
	variable span  = abs(x1 - x0)
	if(numtype(span) || span == 0)
		return 0
	endif
	Slider t3_xleft_sl, win=$win, limits={min(x0, x1) - span, max(x0, x1) + span, 0}
	Slider t3_xright_sl, win=$win, limits={min(x0, x1) - span, max(x0, x1) + span, 0}
	return 1
End

Function VP_SetOffsetLimits(string win, string graph, string axis, string control)

	string   range = VP_InitialRange(graph, axis)
	variable span  = abs(str2num(StringFromList(1, range, ",")) - str2num(StringFromList(0, range, ",")))
	if(numtype(span) || span == 0)
		return 0
	endif
	Slider $(control + "_sl"), win=$win, limits={-span, span, 0}
	SetVariable $control, win=$win, limits={-Inf, Inf, span / 100}
	return 1
End

Function VP_UPSLEIPSParamProc(STRUCT WMSetVariableAction &sva) : SetVariableControl

	if(sva.eventCode == 1 || sva.eventCode == 2 || sva.eventCode == 3)
		VP_UpdateUPSLEIPSGraph()
	endif
	return 0
End

Function VP_UPSLEIPSViewProc(STRUCT WMSetVariableAction &sva) : SetVariableControl

	if(sva.eventCode == 1 || sva.eventCode == 2 || sva.eventCode == 3)
		VP_ApplyUPSLEIPSView()
	endif
	return 0
End

Function VP_UPSLEIPSSliderProc(STRUCT WMSliderAction &sa) : SliderControl

	if(sa.eventCode & 1)
		VP_ApplyUPSLEIPSView()
	endif
	return 0
End

Function VP_UPSLEIPSAutoProc(STRUCT WMCheckboxAction &cba) : CheckBoxControl

	if(cba.eventCode == 2 && cba.checked)
		VP_AutoFillUPSLEIPS()
	endif
	return 0
End

Function ButtonProc_create_UPSLEIPS_graph(string ctrlName) : ButtonControl

	draw_UPSLEIPS_graph()
End

Function ButtonProc_create_UPSLEIPS_VP(STRUCT WMButtonAction &ba) : ButtonControl

	if(ba.eventCode == 2)
		draw_UPSLEIPS_graph()
		VP_RefreshUPSLEIPSControls(ba.win)
	endif
	return 0
End

Function ButtonProc_target_UPSLEIPS_VP(STRUCT WMButtonAction &ba) : ButtonControl

	if(ba.eventCode != 2)
		return 0
	endif
	if(VP_SelectUPSLEIPSGraph(WinName(0, 1)) < 0)
		Abort "The top graph is not a UPS-LEIPS graph made by this panel."
	endif
	VP_RefreshUPSLEIPSControls(ba.win)
	VP_UpdateUPSLEIPSGraph()
	return 0
End

Function ButtonProc_reset_UPSLEIPS_VP(STRUCT WMButtonAction &ba) : ButtonControl

	if(ba.eventCode == 2)
		VP_ResetUPSLEIPSView(str2num(GetUserData(ba.win, ba.ctrlName, "which")))
	endif
	return 0
End

//make_create_macro_text_allを前もって元のpxpで作っておく。
//load_waves_from_a_pxpでpxpを読み込む
//substitute_root_folderでrootフォルダ名を変える。
//text_waveをprocedure windowに貼る
Function substitute_root_folder(WAVE/T textwave_of_creation_macro, string data_folder)

	variable length_of_wave = numpnts(textwave_of_creation_macro)

	variable index = 0
	for(index = 0; index < length_of_wave; index++)
		textwave_of_creation_macro[index] = replacestring("root:", textwave_of_creation_macro[index], data_folder)
	endfor
End

Function load_waves_from_a_pxp()

	string fileList_VP = get_a_filepath_VP(".pxp")
	if(strlen(fileList_VP) == 0)
		return -1
	endif

	variable index       = 0
	string   a_file_path = Stringfromlist(index, fileList_VP)
	string   file_name   = a_file_path
	format_filename_VP(file_name)
	if(strlen(file_name) == 0)
		return -1
	endif

	setdatafolder root:

	newdataFolder/O/S $(file_name)
	LoadData/O=1/P=path_for_VP/Q/R/L=1 a_file_path // /L=7 -> all
	setdatafolder root:
End

Function/S get_filelist_VP(string file_extension)

	GetFileFolderInfo/D/Q/Z=2
	if(V_flag != 0)
		abort
		//return ""		                    // フォルダ選択ダイアログがキャンセルされたら終了
	endif
	Newpath/Q/O path_for_VP, S_path

	// Check measurement device and load data
	string file_list = IndexedFile(path_for_VP, -1, file_extension)
	file_list = sortlist(file_list, ";", 16)
	return file_list
End

Function/S get_a_filepath_VP(string fileFilters)

	string Filepath = ""
	variable a

	OPEN/D/R/F=fileFilters/Z=2 a
	if(V_flag != 0 || strlen(S_fileName) == 0)
		return ""
	endif
	string Filename = S_fileName
	get_filepath_from_S_filename_VP(Filename, Filepath)

	Newpath/C/O path_for_VP, Filepath

	print "Open the following file: ", Filename

	return Filename
End

Function make_create_macro_text_all(string output_textwave_name)

	string   graph_list    = WinList("*", ";", "WIN:1")
	string   current_graph = ""
	variable num_of_graph  = itemsinlist(graph_list)
	make/O/T/N=0 $(output_textwave_name)
	WAVE/T   output_wave = $(output_textwave_name)
	variable index       = 0
	for(index = 0; index < num_of_graph; index++)

		current_graph = stringfromlist(index, graph_list)
		make_create_macro_base(current_graph, output_wave)
	endfor
End

Function make_a_create_macro_text(string graph_name, string output_textwave_name, string folder_name)

	make/O/T/N=0 $(output_textwave_name)
	WAVE/T output_wave = $(output_textwave_name)
	make_create_macro_base(graph_name, output_wave)
End

Function make_create_macro_base(string graph_name, WAVE/T output_text_wave)

	string text_buff
	text_buff = WinRecreation(graph_name, 0)
	text_buff = ReplaceString("\t", text_buff, "")
	str_to_textwave(text_buff, output_text_wave, "\r")
End

Function str_to_textwave(string text_str, WAVE/T output_text_wave, string splitchar)

	variable length_of_str = strlen(text_str)
	if(length_of_str == 0 || strlen(splitchar) == 0)
		return 0
	endif
	variable start        = numpnts(output_text_wave)
	variable written      = 0
	variable index_before = 0
	variable pos          = 0
	variable step         = strlen(splitchar)
	for(;;)
		pos = strsearch(text_str, splitchar, index_before)
		if(pos < 0)
			break
		endif
		Redimension/N=(start + written + 1) output_text_wave
		if(pos > index_before)
			output_text_wave[start + written] = text_str[index_before, pos - 1]
		else
			output_text_wave[start + written] = ""
		endif
		written     += 1
		index_before = pos + step
	endfor
	if(index_before < length_of_str)
		Redimension/N=(start + written + 1) output_text_wave
		output_text_wave[start + written] = text_str[index_before, length_of_str - 1]
	endif
End

Function initialize_UPS_analysis_VP()

	Newdatafolder/O root:Macro_VP:UPS_analysis
	VP_InitTables()

	WAVE Voltage_UPS_wave        = root:Macro_VP:UPS_analysis:Voltage_UPS_wave
	WAVE EVBM_UPS_wave           = root:Macro_VP:UPS_analysis:EVBM_UPS_wave
	WAVE Ecutoff_UPS_wave        = root:Macro_VP:UPS_analysis:Ecutoff_UPS_wave
	WAVE IP_UPS_wave             = root:Macro_VP:UPS_analysis:IP_UPS_wave
	WAVE Voltage_for_IP_UPS_wave = root:Macro_VP:UPS_analysis:Voltage_for_IP_UPS_wave

	Edit/W=(5, 53, 510, 253)/N=Table_UPS_analysis Voltage_UPS_wave, EVBM_UPS_wave, Voltage_for_IP_UPS_wave, Ecutoff_UPS_wave, IP_UPS_wave
End

Function fit_UPS_analysis_VP()

	WAVE Voltage_UPS_wave        = root:Macro_VP:UPS_analysis:Voltage_UPS_wave
	WAVE EVBM_UPS_wave           = root:Macro_VP:UPS_analysis:EVBM_UPS_wave
	WAVE Ecutoff_UPS_wave        = root:Macro_VP:UPS_analysis:Ecutoff_UPS_wave
	WAVE IP_UPS_wave             = root:Macro_VP:UPS_analysis:IP_UPS_wave
	WAVE Voltage_for_IP_UPS_wave = root:Macro_VP:UPS_analysis:Voltage_for_IP_UPS_wave

	Make/O/WAVE/N=5 root:Macro_VP:wave_UPS_analysis
	WAVE/WAVE wave_UPS_analysis = root:Macro_VP:wave_UPS_analysis

	wave_UPS_analysis[0] = Voltage_UPS_wave
	wave_UPS_analysis[1] = Voltage_for_IP_UPS_wave
	wave_UPS_analysis[2] = EVBM_UPS_wave
	wave_UPS_analysis[3] = Ecutoff_UPS_wave
	wave_UPS_analysis[4] = IP_UPS_wave

	make_graph_EVBM_vs_Bias(wave_UPS_analysis[2], wave_UPS_analysis[0])
	fitting_UPSanalysis(wave_UPS_analysis[2], wave_UPS_analysis[0])

	make_graph_Ecutoff_vs_Bias(wave_UPS_analysis[3], wave_UPS_analysis[1])
	fitting_UPSanalysis(wave_UPS_analysis[3], wave_UPS_analysis[1])

	make_graph_IP_vs_Bias(wave_UPS_analysis[4], wave_UPS_analysis[1])
	fitting_UPSanalysis(wave_UPS_analysis[4], wave_UPS_analysis[1])
End

Function make_graph_Ecutoff_vs_Bias(WAVE wave_y, WAVE wave_x)

	SVAR Svar_sample_name = root:Macro_VP:UPS_analysis:sample_name
	Display/W=(300, 436, 607, 663)
	AppendToGraph wave_y vs wave_x
	ModifyGraph margin(left)=48, margin(bottom)=42, expand=-1, gfSize=13, width=226.772
	ModifyGraph height=170.079
	ModifyGraph mode($(nameofwave(wave_y)))=3
	ModifyGraph marker($(nameofwave(wave_y)))=19
	ModifyGraph tick=2
	ModifyGraph mirror=1
	ModifyGraph nticks=10
	Label left, "Binding energy  of \\f02E\\B\\f00cut-off\\M / eV"
	Label bottom, "Applied Bias\\f02 E\\B\\f00bias\\M / V"
	SetAxis left, *, 20
	SetAxis bottom, -12, 0
	TextBox/C/N=text_sample_name/F=0/B=1/A=LC/X=5.00/Y=40.00 Svar_sample_name
End

Function make_graph_EVBM_vs_Bias(WAVE wave_y, WAVE wave_x)

	SVAR Svar_sample_name = root:Macro_VP:UPS_analysis:sample_name
	Display/W=(301, 692, 608, 919)
	AppendToGraph wave_y vs wave_x
	ModifyGraph margin(left)=48, margin(bottom)=42, expand=-1, gfSize=13, width=226.772
	ModifyGraph height=170.079
	ModifyGraph mode($(nameofwave(wave_y)))=3
	ModifyGraph marker($(nameofwave(wave_y)))=16
	ModifyGraph msize($(nameofwave(wave_y)))=3
	ModifyGraph tick=2
	ModifyGraph mirror=1
	ModifyGraph nticks=10
	Label left, "Binding energy of \\f02E\\B\\f00VBM\\M / eV"
	Label bottom, "Applied Bias\\f02 E\\B\\f00bias\\M / V"
	SetAxis left, *, *
	SetAxis bottom, -12, 2
	TextBox/C/N=text_sample_name/F=0/B=1/A=LC/X=5.00/Y=40.00 Svar_sample_name
End

Function make_graph_IP_vs_Bias(WAVE wave_y, WAVE wave_x)

	SVAR Svar_sample_name = root:Macro_VP:UPS_analysis:sample_name
	Display/W=(305, 948, 612, 1175)
	AppendToGraph wave_y vs wave_x
	ModifyGraph margin(left)=48, margin(bottom)=42, expand=-1, gfSize=13, width=226.772
	ModifyGraph height=170.079
	ModifyGraph mode($(nameofwave(wave_y)))=3
	ModifyGraph marker($(nameofwave(wave_y)))=19
	ModifyGraph tick=2
	ModifyGraph mirror=1
	ModifyGraph nticks=10
	Label left, "Ionization potential (IP) / eV"
	Label bottom, "Applied Bias\\f02 E\\B\\f00bias\\M / V"
	SetAxis left, 2, 10
	SetAxis bottom, -12, 2
	TextBox/C/N=text_sample_name/F=0/B=1/A=LC/X=5.00/Y=40.00 Svar_sample_name
End

Function fitting_UPSanalysis(WAVE wave_y, WAVE wave_x)

	Make/FREE/D/N=0 fitX, fitY
	if(VP_FinitePairs(wave_y, wave_x, fitY, fitX) < 3)
		Print "Skipped bias fit: at least three finite measurement pairs are required."
		return -1
	endif
	Make/FREE/D/N=2 wave_coef
	variable V_fitError = 0
	CurveFit/Q/N line, kwCWave=wave_coef, fitY/X=fitX
	if(V_fitError)
		return -1
	endif
	Duplicate/O wave_coef, root:Macro_VP:UPS_analysis:wave_coef
	DFREF    folder  = GetWavesDataFolderDFR(wave_y)
	string   fitName = CleanupName("fit_" + NameOfWave(wave_y), 0)
	variable xmin    = WaveMin(fitX)
	variable xmax    = WaveMax(fitX)
	Make/D/O/N=2 folder:$fitName
	WAVE fit = folder:$fitName
	SetScale/I x, xmin, xmax, "", fit
	fit = wave_coef[0] + wave_coef[1] * x
	if(WhichListItem(fitName, TraceNameList("", ";", 1)) < 0)
		AppendToGraph fit
	endif
	TextBox/C/N=text_fit/F=0/A=MC/X=9.25/Y=-32.94 "y = " + num2str(round(wave_coef[1] * 1000) * 0.001) + "x + " + num2str(round(wave_coef[0] * 1000) * 0.001) + " eV"
	return 0
End

Function ButtonProc_initialize_UPS_analysis_VP(string ctrlName) : ButtonControl

	initialize_UPS_analysis_VP()
End

Function ButtonProc_analyze_UPS_spectra_VP(string ctrlName) : ButtonControl

	fit_UPS_analysis_VP()
End

Function SetVarProc_UPS_analysis_VP(string ctrlName, variable varNum, string varStr, string varName) : SetVariableControl

	SVAR Svar_sample_name = root:Macro_VP:UPS_analysis:sample_name
	if(strlen(WinName(0, 1)))
		TextBox/C/N=text_sample_name/F=0/B=1/A=LC/X=5.00/Y=40.00 Svar_sample_name
	endif
	VP_UpdateBiasGraphLabels()
End

Function put_cursor_for_VB_fitting()

	if(strlen(WinName(0, 1)) == 0)
		Abort "Open a spectrum graph first."
	endif
	showinfo/CP={0, 1}
	VP_PlaceCursor("A", 0, 900)
	VP_PlaceCursor("B", 0, 960)
	VP_PlaceCursor("C", 0, 1500)
	VP_PlaceCursor("D", 0, 1800)
End

Function put_cursor_for_IP_fitting()

	if(strlen(WinName(0, 1)) == 0)
		Abort "Open a spectrum graph first."
	endif
	showinfo/CP={0, 1, 2, 3}
	VP_PlaceCursor("A", 0, 1800)
	VP_PlaceCursor("B", 0, 1900)
	VP_PlaceCursor("C", 0, 2400)
	VP_PlaceCursor("D", 0, 2800)
	VP_PlaceCursor("E", 0, 780)
	VP_PlaceCursor("F", 0, 800)
	VP_PlaceCursor("G", 0, 300)
	VP_PlaceCursor("H", 0, 500)
End

Function put_cursor_for_REELS_fitting()

	if(strlen(WinName(0, 1)) == 0)
		Abort "Open a spectrum graph first."
	endif
	showinfo/CP={0, 1}
	VP_PlaceCursor("A", 0, 242)
	VP_PlaceCursor("B", 0, 232)
	VP_PlaceCursor("C", 0, 264)
	VP_PlaceCursor("D", 0, 271)
End

Function put_cursor_for_LEIPS_fitting()

	if(strlen(WinName(0, 1)) == 0)
		Abort "Open a spectrum graph first."
	endif
	showinfo/CP={0, 1}
	VP_PlaceCursor("A", 0, 100)
	VP_PlaceCursor("B", 0, 130)
	VP_PlaceCursor("C", 0, 5)
	VP_PlaceCursor("D", 0, 20)
End

Function ButtonProc_for_VB_fitting_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	put_cursor_for_VB_fitting()
	VP_UpdateLiveHooks()
End

Function ButtonProc_for_IP_fitting_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	put_cursor_for_IP_fitting()
	VP_UpdateLiveHooks()
End

Function ButtonProc_for_LEIPS_fitting(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	put_cursor_for_LEIPS_fitting()
	VP_UpdateLiveHooks()
End

Function ButtonProc_for_REELS_style(string ctrlName) : ButtonControl

	if(strlen(WinName(0, 1)) == 0)
		Abort "Open the REELS spectrum graph first."
	endif
	// E_loss is the default axis; Shift keeps the kinetic-energy style.
	variable keys = GetKeyState(0)
	if(keys & 4)
		graph_style_REELS()
	else
		change_Ek_to_Eloss_REELS()
	endif
	// The graph just styled or created is the REELS graph.
	VP_LinkTabGraph(4, WinName(0, 1))
End

Function graph_style_REELS()

	graphstyle_VP()
	SetAxis/A bottom
	Label bottom, "\\Z16\\f01Kinetic Energy / eV"
End

Function ButtonProc_for_REELS_fitting(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	calc_VBM_or_Ecutoff_or_EA(4)
	VP_LinkTopGraphIfNone(4)
End

Function change_Ek_to_Eloss_REELS()

	if(strlen(WinName(0, 1)) == 0)
		Abort "Open the REELS spectrum graph first."
	endif
	string Y_wave_name_REELS = stringfromlist(0, traceNameList("", ";", 1))
	WAVE/Z wave_Y_REELS      = TraceNameToWaveRef("", Y_wave_name_REELS)
	WAVE/Z wave_X_REELS      = XWaveRefFromTrace("", Y_wave_name_REELS)
	if(!WaveExists(wave_Y_REELS) || !WaveExists(wave_X_REELS))
		Abort "The top graph must have a REELS trace with an explicit X wave."
	endif
	if(StringMatch(NameOfWave(wave_X_REELS), "*_Eloss"))
		Abort "The top graph already uses an E_loss axis."
	endif

	STRUCT Rect graph_pos
	calc_graph_position(graph_pos)

	DFREF  xFolder   = GetWavesDataFolderDFR(wave_X_REELS)
	string elossName = VP_SuffixedName(NameOfWave(wave_X_REELS), "_Eloss")
	duplicate/O wave_X_REELS, xFolder:$elossName

	WAVE wave_X_VB_loss = xFolder:$elossName

	wave_X_VB_loss -= 1000
	wave_X_VB_loss *= -1

	Display/W=(graph_pos.left, graph_pos.top, graph_pos.right, graph_pos.bottom)
	appendtograph wave_Y_REELS vs wave_X_VB_loss
	graph_style_REELS()
	SetAxis/A/R bottom
	Label bottom, "\\Z16\\f01Electron loss energy / eV"
	TextBox/C/N=text_REELS/F=0/A=LC/X=3.00/Y=41.00 "\\f01REELS"
	ModifyGraph noLabel(left)=1
	ModifyGraph margin(left)=28
	ModifyGraph margin(right)=28

	put_cursor_for_REELS_fitting()
End

// Loaded spectra fill a 4-column grid in loading order. In a new experiment the usual
// order VB, IP -5/-7/-10 V, LEET, LEET(der), LEIPS fills row 1 and row 2 up to column 3;
// derived graphs use fixed slots: LEIPS vs E_vac (col 4, row 2), LEET/LEET(der)/LEIPS
// (col 1, row 3), E_cut-off, E_VBM, IP vs bias (cols 2-4, row 3), UPS-LEIPS (col 1, row 4).
Constant VP_GRAPH_COLUMNS = 4

Function calc_graph_position(STRUCT Rect &graph_pos)

	NewDataFolder/O root:Macro_VP
	NVAR/Z count_of_plot = root:Macro_VP:plotn
	if(!NVAR_Exists(count_of_plot))
		variable/G root:Macro_VP:plotn = 0
		NVAR       count_of_plot       = root:Macro_VP:plotn
	endif
	VP_GraphSlot(mod(count_of_plot, VP_GRAPH_COLUMNS), floor(count_of_plot / VP_GRAPH_COLUMNS), graph_pos)
	count_of_plot += 1
End

// Window rectangle (points) of grid column col and row row, both from 0.
Function VP_GraphSlot(variable col, variable row, STRUCT Rect &graph_pos)

	graph_pos.left   = 322 * col
	graph_pos.top    = 53 + 258 * row
	graph_pos.right  = graph_pos.left + 321
	graph_pos.bottom = graph_pos.top + 229
End

Function get_filepath_from_S_filename_VP(string name_S_filename, string &output_path)

	string last_part = ParseFilePath(0, name_S_filename, ":", 1, 0)

	variable len_of_last_part = strlen(last_part) + 1

	output_path = name_S_filename[0, strlen(name_S_filename) - len_of_last_part]
	//print output_path
End

Function/S num2str_for_VP(variable input_variable, string format_string)

	string output = ""
	sprintf output, format_string, input_variable

	return output
End

Function ButtonProc_convert_Evac_VP(string ctrlName) : ButtonControl

	NVAR order_of_waves = root:Macro_VP:No_of_LEIPS_wave
	convert_Vbias_to_Evac_and_draw_graph(order_of_waves)
	put_cursor_for_LEIPS_fitting()
	// The new LEIPS vs E_vac graph is the LEIPS graph.
	VP_LinkTabGraph(2, WinName(0, 1))
End

Function ButtonProc_forREELS_cursor(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	put_cursor_for_REELS_fitting()
	VP_UpdateLiveHooks()
End

// ============================================================
// Analysis panel tabs
// ============================================================

Function VP_TabProc(STRUCT WMTabControlAction &tca) : TabControl

	if(tca.eventCode == 2)
		VP_ShowPanelTab(tca.win, tca.tab)
		string graph = VP_TabGraph(tca.tab)
		if(tca.tab == 1)
			NVAR/Z bias = root:Macro_VP:UPS_bias_V
			graph = ""
			if(NVAR_Exists(bias))
				graph = VP_BiasGraph(bias)
			endif
		endif
		if(strlen(graph))
			DoWindow/F $graph
		endif
	endif
	return 0
End

Function VP_ShowPanelTab(string win, variable tab)

	string   controls
	variable i
	if(tab < 0 || tab > 4 || numtype(tab))
		tab = 0
	endif
	// Hide the other tabs first: hiding erases a control's area, which would
	// otherwise clip the edges of overlapping controls shown earlier.
	for(i = 0; i < 5; i += 1)
		controls = ControlNameList(win, ";", "t" + num2str(i) + "_*")
		if(i != tab && ItemsInList(controls))
			ModifyControlList controls, win=$win, disable=1
		endif
	endfor
	controls = ControlNameList(win, ";", "t" + num2str(tab) + "_*")
	if(ItemsInList(controls))
		ModifyControlList controls, win=$win, disable=0
	endif
	TabControl vp_tabs, win=$win, value=tab
	variable/G root:Macro_VP:VP_panel_tab = tab
	if(tab == 1)
		VP_RefreshBiasTabs(win)
	elseif(tab == 3)
		VP_RefreshUPSLEIPSControls(win)
	endif
	VP_SyncTabGraphPopups(win)
	VP_UpdateLiveHooks()
	VP_DrawTabGuides(win, tab)
End

// Downward flow arrow, as in the v8.3.8 panel.
Function VP_DrawArrow(string win, variable x, variable y1, variable y2)

	SetDrawEnv/W=$win linethick=2, arrow=1, arrowfat=0.8
	DrawLine/W=$win x, y1, x, y2
End

Function VP_DrawLabel(string win, variable x, variable y, string text, variable right)

	SetDrawEnv/W=$win fsize=11, textxjust=SelectNumber(right, 0, 2)
	DrawText/W=$win x, y, text
End

// Two results joined by a bar, then one arrow down to the next step.
Function VP_DrawJoin(string win, variable xLeft, variable xRight, variable y, variable yEnd)

	SetDrawEnv/W=$win linethick=2
	DrawLine/W=$win xLeft, y, xRight, y
	VP_DrawArrow(win, (xLeft + xRight) / 2, y, yEnd)
End

// One step feeding two columns: a short stem, a bar, then an arrow into each column.
Function VP_DrawSplit(string win, variable xStem, variable yTop, variable yBar, variable xLeft, variable xRight, variable yEnd)

	SetDrawEnv/W=$win linethick=2
	DrawLine/W=$win xStem, yTop, xStem, yBar
	SetDrawEnv/W=$win linethick=2
	DrawLine/W=$win xLeft, yBar, xRight, yBar
	VP_DrawArrow(win, xLeft, yBar, yEnd)
	VP_DrawArrow(win, xRight, yBar, yEnd)
End

// Guides live on the ProgBack layer and are redrawn for the visible tab only.
Function VP_DrawTabGuides(string win, variable tab)

	SetDrawLayer/W=$win/K ProgBack
	switch(tab)
		case 0:
			VP_DrawArrow(win, 116, 68, 82)
			VP_DrawArrow(win, 116, 106, 110)
			VP_DrawArrow(win, 116, 140, 158)
			VP_DrawLabel(win, 18, 157, "Cursor(A, B)", 0)
			VP_DrawArrow(win, 116, 194, 212)
			VP_DrawLabel(win, 18, 211, "Cursor(C, D)", 0)
			VP_DrawArrow(win, 116, 248, 266)
			break
		case 1:
			VP_DrawSplit(win, 225, 180, 186, 117, 333, 204)
			VP_DrawLabel(win, 24, 203, "Cursor(E, F)", 0)
			VP_DrawLabel(win, 426, 203, "Cursor(A, B)", 1)
			VP_DrawArrow(win, 117, 236, 250)
			VP_DrawArrow(win, 333, 236, 250)
			VP_DrawLabel(win, 24, 249, "Cursor(G, H)", 0)
			VP_DrawLabel(win, 426, 249, "Cursor(C, D)", 1)
			VP_DrawArrow(win, 117, 282, 296)
			VP_DrawArrow(win, 333, 282, 296)
			VP_DrawJoin(win, 117, 333, 312, 366)
			break
		case 2:
			SetDrawEnv/W=$win linefgc=(39321, 39321, 39321), dash=3
			DrawLine/W=$win 226, 74, 226, 414
			VP_DrawArrow(win, 116, 148, 162)
			VP_DrawArrow(win, 116, 189, 203)
			VP_DrawArrow(win, 116, 255, 269)
			VP_DrawArrow(win, 336, 158, 170)
			VP_DrawArrow(win, 336, 194, 208)
			VP_DrawArrow(win, 336, 236, 252)
			VP_DrawLabel(win, 238, 250, "Cursor(A, B)", 0)
			VP_DrawArrow(win, 336, 286, 302)
			VP_DrawLabel(win, 238, 300, "Cursor(C, D)", 0)
			VP_DrawArrow(win, 336, 336, 352)
			break
		case 3:
			SetDrawEnv/W=$win linefgc=(39321, 39321, 39321), dash=3
			DrawLine/W=$win 16, 266, 436, 266
			break
		case 4:
			VP_DrawArrow(win, 116, 66, 80)
			VP_DrawArrow(win, 116, 112, 126)
			VP_DrawArrow(win, 116, 150, 154)
			VP_DrawArrow(win, 116, 182, 198)
			VP_DrawLabel(win, 18, 197, "Cursor(A, B)", 0)
			VP_DrawArrow(win, 116, 230, 246)
			VP_DrawLabel(win, 18, 245, "Cursor(C, D)", 0)
			VP_DrawArrow(win, 116, 278, 292)
			break
		default:
			break
	endswitch
	SetDrawLayer/W=$win UserBack
End

// ============================================================
// Biased UPS: IP of each biased spectrum and extrapolation to 0 V
//
// As in v8.3.8, the VBM (cursors A-D) and the cut-off (cursors E-H) are
// both fitted on the same biased spectrum, and
//   IP(V_bias) = hν − (E_cut − E_VBM)
// The bias shifts both edges equally, so it cancels in the difference.
// Each bias is one table row and one sub-tab; its values persist while
// other biases are analysed. IP(V_bias) is extrapolated to V_bias = 0.
// The 0 V valence band VBM (tab ①) is kept separately for UPS-LEIPS.
// ============================================================

Constant VP_UPS_hv = 21.22

Function VP_InitBiasTable()

	NewDataFolder/O root:Macro_VP
	NewDataFolder/O root:Macro_VP:UPS_bias
	variable created = !WaveExists(root:Macro_VP:UPS_bias:Bias_V)
	string   names   = "Bias_V;EVBM_bias;Ecut_bias;IP_bias"
	string   path
	variable i
	for(i = 0; i < ItemsInList(names); i += 1)
		path = "root:Macro_VP:UPS_bias:" + StringFromList(i, names)
		if(!WaveExists($path))
			Make/D/N=0 $path
		endif
	endfor
	names = "EVBM_source;Ecut_source;Graph_name"
	for(i = 0; i < ItemsInList(names); i += 1)
		path = "root:Macro_VP:UPS_bias:" + StringFromList(i, names)
		if(!WaveExists($path))
			Make/T/N=0 $path
		endif
	endfor
	if(created)
		WAVE biasW = root:Macro_VP:UPS_bias:Bias_V
		Redimension/N=3 biasW
		biasW[0] = -5
		biasW[1] = -7
		biasW[2] = -10
	endif
	VP_BiasNormalize()
End

// Rows are defined by Bias_V; other columns are padded with NaN or "" or cut to match.
Function VP_BiasNormalize()

	WAVE     biasW = root:Macro_VP:UPS_bias:Bias_V
	string   names = "EVBM_bias;Ecut_bias;IP_bias"
	variable n     = numpnts(biasW)
	variable i, old
	for(i = 0; i < ItemsInList(names); i += 1)
		WAVE column = $("root:Macro_VP:UPS_bias:" + StringFromList(i, names))
		old = numpnts(column)
		if(old != n)
			Redimension/N=(n) column
			if(n > old)
				column[old, n - 1] = NaN
			endif
		endif
	endfor
	names = "EVBM_source;Ecut_source;Graph_name"
	for(i = 0; i < ItemsInList(names); i += 1)
		WAVE/T text = $("root:Macro_VP:UPS_bias:" + StringFromList(i, names))
		if(numpnts(text) != n)
			Redimension/N=(n) text
		endif
	endfor
End

// Biases nearest to 0 V come first, matching the sub-tab order.
Function VP_SortBiasTable()

	WAVE   biasW  = root:Macro_VP:UPS_bias:Bias_V
	WAVE   vbmW   = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE   ecutW  = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE   ipW    = root:Macro_VP:UPS_bias:IP_bias
	WAVE/T vbmS   = root:Macro_VP:UPS_bias:EVBM_source
	WAVE/T ecutS  = root:Macro_VP:UPS_bias:Ecut_source
	WAVE/T graphs = root:Macro_VP:UPS_bias:Graph_name
	if(numpnts(biasW) > 1)
		Sort/R biasW, biasW, vbmW, ecutW, ipW, vbmS, ecutS, graphs
	endif
End

// Row of a bias, or -1. With create=1 a missing bias gets an empty row.
Function VP_BiasRow(variable bias, variable create)

	if(numtype(bias))
		return -1
	endif
	VP_InitBiasTable()
	WAVE     biasW = root:Macro_VP:UPS_bias:Bias_V
	variable n     = numpnts(biasW)
	variable i
	for(i = 0; i < n; i += 1)
		if(abs(biasW[i] - bias) < 1e-6)
			return i
		endif
	endfor
	if(!create)
		return -1
	endif
	WAVE   vbmW   = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE   ecutW  = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE   ipW    = root:Macro_VP:UPS_bias:IP_bias
	WAVE/T vbmS   = root:Macro_VP:UPS_bias:EVBM_source
	WAVE/T ecutS  = root:Macro_VP:UPS_bias:Ecut_source
	WAVE/T graphs = root:Macro_VP:UPS_bias:Graph_name
	Redimension/N=(n + 1) biasW, vbmW, ecutW, ipW, vbmS, ecutS, graphs
	graphs[n] = ""
	biasW[n]  = bias
	vbmW[n]   = NaN
	ecutW[n]  = NaN
	ipW[n]    = NaN
	vbmS[n]   = ""
	ecutS[n]  = ""
	VP_SortBiasTable()
	return VP_BiasRow(bias, 0)
End

Function VP_VBM0Ready()

	NVAR/Z vbm0  = root:Macro_VP:VBM_0V
	NVAR/Z valid = root:Macro_VP:VP_VBM0_valid
	return NVAR_Exists(vbm0) && NVAR_Exists(valid) && valid == 1 && numtype(vbm0) == 0
End

Function VP_InvalidateIP0()

	variable/G root:Macro_VP:IP0_UPS       = NaN
	variable/G root:Macro_VP:IP0_UPS_sigma = NaN
	variable/G root:Macro_VP:IP0_UPS_slope = NaN
	variable/G root:Macro_VP:VP_IP0_valid  = 0
End

// IP needs both edges, fitted on one spectrum. Empty sources (typed values) are accepted.
Function VP_UpdateBiasIP()

	VP_InitBiasTable()
	WAVE   vbm   = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE   ecut  = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE   ip    = root:Macro_VP:UPS_bias:IP_bias
	WAVE/T vbmS  = root:Macro_VP:UPS_bias:EVBM_source
	WAVE/T ecutS = root:Macro_VP:UPS_bias:Ecut_source
	variable i
	for(i = 0; i < numpnts(ip); i += 1)
		if(numtype(vbm[i]) || numtype(ecut[i]) || cmpstr(vbmS[i], ecutS[i]) != 0)
			ip[i] = NaN
		else
			ip[i] = VP_UPS_hv - (ecut[i] - vbm[i])
		endif
	endfor
End

// kind 1 stores the VBM, kind 2 the cut-off of the spectrum measured at this bias.
Function VP_SetBiasEdge(variable bias, variable kind, variable value, string source)

	if(numtype(bias) || numtype(value) || (kind != 1 && kind != 2))
		return -1
	endif
	variable row     = VP_BiasRow(bias, 1)
	string   column  = SelectString(kind == 1, "Ecut", "EVBM")
	WAVE     values  = $("root:Macro_VP:UPS_bias:" + column + "_bias")
	WAVE/T   sources = $("root:Macro_VP:UPS_bias:" + column + "_source")
	values[row]  = value
	sources[row] = source
	VP_UpdateBiasIP()
	VP_RefreshIP0()
	VP_RefreshBiasDisplay()
	return 0
End

Function VP_RemoveBias(variable bias)

	variable row = VP_BiasRow(bias, 0)
	if(row < 0)
		return -1
	endif
	WAVE   biasW = root:Macro_VP:UPS_bias:Bias_V
	WAVE   vbmW  = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE   ecutW = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE   ipW   = root:Macro_VP:UPS_bias:IP_bias
	WAVE/T vbmS  = root:Macro_VP:UPS_bias:EVBM_source
	WAVE/T ecutS = root:Macro_VP:UPS_bias:Ecut_source
	if(numpnts(biasW) <= 1)
		return -1
	endif
	WAVE/T graphs = root:Macro_VP:UPS_bias:Graph_name
	DeletePoints row, 1, biasW, vbmW, ecutW, ipW, vbmS, ecutS, graphs
	VP_RefreshIP0()
	NVAR/Z selected = root:Macro_VP:UPS_bias_V
	if(NVAR_Exists(selected) && abs(selected - bias) < 1e-6)
		selected = biasW[min(row, numpnts(biasW) - 1)]
	endif
	VP_RefreshBiasDisplay()
	return 0
End

// Keeps the bias tabs, removes every measured value.
Function VP_ClearBiasValues()

	VP_InitBiasTable()
	WAVE   vbmW  = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE   ecutW = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE   ipW   = root:Macro_VP:UPS_bias:IP_bias
	WAVE/T vbmS  = root:Macro_VP:UPS_bias:EVBM_source
	WAVE/T ecutS = root:Macro_VP:UPS_bias:Ecut_source
	if(numpnts(vbmW))
		vbmW  = NaN
		ecutW = NaN
		ipW   = NaN
		vbmS  = ""
		ecutS = ""
	endif
	VP_RefreshIP0()
	VP_RefreshBiasDisplay()
End

// Copies the selected bias row into the globals shown in the bias sub-tab.
Function VP_RefreshBiasDisplay()

	NVAR/Z   selected = root:Macro_VP:UPS_bias_V
	variable bias     = NaN
	if(NVAR_Exists(selected))
		bias = selected
	endif
	variable   row                        = VP_BiasRow(bias, 0)
	variable/G root:Macro_VP:UPS_sel_VBM  = NaN
	variable/G root:Macro_VP:UPS_sel_Ecut = NaN
	variable/G root:Macro_VP:UPS_sel_IP   = NaN
	string/G root:Macro_VP:UPS_sel_status
	NVAR selVBM  = root:Macro_VP:UPS_sel_VBM
	NVAR selEcut = root:Macro_VP:UPS_sel_Ecut
	NVAR selIP   = root:Macro_VP:UPS_sel_IP
	SVAR status  = root:Macro_VP:UPS_sel_status
	if(row < 0)
		status = "Select or add a bias tab."
		return 0
	endif
	WAVE   vbmW  = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE   ecutW = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE   ipW   = root:Macro_VP:UPS_bias:IP_bias
	WAVE/T vbmS  = root:Macro_VP:UPS_bias:EVBM_source
	WAVE/T ecutS = root:Macro_VP:UPS_bias:Ecut_source
	selVBM  = vbmW[row]
	selEcut = ecutW[row]
	selIP   = ipW[row]
	if(numtype(vbmW[row]) && numtype(ecutW[row]))
		status = "Not analysed yet at " + num2str(bias) + " V."
	elseif(numtype(vbmW[row]) || numtype(ecutW[row]))
		status = "Spectrum: " + ParseFilePath(0, vbmS[row] + ecutS[row], ":", 1, 0) + "  (one edge missing)"
	elseif(cmpstr(vbmS[row], ecutS[row]) != 0)
		status = "VBM and cut-off come from different spectra. Recalculate one of them."
	else
		status = "Spectrum: " + ParseFilePath(0, ecutS[row], ":", 1, 0)
	endif
	return 0
End

Function VP_SelectBias(variable bias)

	variable/G root:Macro_VP:UPS_bias_V = bias
	VP_RefreshBiasDisplay()
End

// Rebuilds the bias sub-tab labels from Bias_V; the tab count is kept in userdata.
Function VP_RefreshBiasTabs(string win)

	ControlInfo/W=$win t1_biastabs
	if(V_flag == 0)
		return 0
	endif
	VP_InitBiasTable()
	WAVE     biasW = root:Macro_VP:UPS_bias:Bias_V
	variable n     = numpnts(biasW)
	variable old   = str2num(GetUserData(win, "t1_biastabs", "count"))
	variable i
	for(i = 0; i < n; i += 1)
		TabControl t1_biastabs, win=$win, tabLabel(i)=num2str(biasW[i]) + " V"
	endfor
	if(numtype(old))
		old = 1
	endif
	for(i = old - 1; i >= n; i -= 1)
		TabControl t1_biastabs, win=$win, tabLabel(i)=""
	endfor
	TabControl t1_biastabs, win=$win, userdata(count)=num2str(n)
	NVAR/Z   selected = root:Macro_VP:UPS_bias_V
	variable row      = -1
	if(NVAR_Exists(selected))
		row = VP_BiasRow(selected, 0)
	endif
	if(row < 0)
		row = 0
		VP_SelectBias(biasW[0])
	else
		VP_RefreshBiasDisplay()
	endif
	TabControl t1_biastabs, win=$win, value=row
	VP_SyncBiasGraphPopup(win)
End

// ---- bias <-> spectrum graph link and live fitting on cursor moves ----

// Linked graph of a bias, or "" if none or the window is gone.
Function/S VP_BiasGraph(variable bias)

	variable row = VP_BiasRow(bias, 0)
	if(row < 0)
		return ""
	endif
	WAVE/T graphs = root:Macro_VP:UPS_bias:Graph_name
	if(WinType(graphs[row]) != 1)
		return ""
	endif
	return graphs[row]
End

// Bias linked to a graph, or NaN.
Function VP_BiasForGraph(string graph)

	VP_InitBiasTable()
	WAVE   biasW  = root:Macro_VP:UPS_bias:Bias_V
	WAVE/T graphs = root:Macro_VP:UPS_bias:Graph_name
	variable i
	for(i = 0; i < numpnts(biasW); i += 1)
		if(strlen(graph) && cmpstr(graphs[i], graph) == 0)
			return biasW[i]
		endif
	endfor
	return NaN
End

// Removes graph from every tab link and bias row before assigning a new link.
Function VP_ClearGraphLinks(string graph)

	if(strlen(graph) == 0)
		return 0
	endif
	string keys = "VB_graph;LEIPS_graph;REELS_graph"
	variable i
	for(i = 0; i < ItemsInList(keys); i += 1)
		SVAR/Z link = $("root:Macro_VP:" + StringFromList(i, keys))
		if(SVAR_Exists(link) && cmpstr(link, graph) == 0)
			link = ""
		endif
	endfor
	if(WaveExists(root:Macro_VP:UPS_bias:Graph_name))
		WAVE/T graphs = root:Macro_VP:UPS_bias:Graph_name
		for(i = 0; i < numpnts(graphs); i += 1)
			if(cmpstr(graphs[i], graph) == 0)
				graphs[i] = ""
			endif
		endfor
	endif
	return 0
End

// graph = "" removes the link. A graph belongs to one tab or one bias at a time.
Function VP_LinkBiasGraph(variable bias, string graph)

	variable row = VP_BiasRow(bias, 1)
	if(row < 0)
		return -1
	endif
	VP_ClearGraphLinks(graph)
	WAVE/T graphs = root:Macro_VP:UPS_bias:Graph_name
	graphs[row] = graph
	VP_UpdateUPSLEIPSSteps()
	VP_UpdateLiveHooks()
	VP_RefreshAnalysisPanels()
	return 0
End

// Graphs offered in the select box; the bias-dependence graphs are left out.
Function/S VP_GraphMenuList()

	string graphs = WinList("*", ";", "WIN:1")
	graphs = RemoveFromList("VP_Ecut_vs_bias;VP_VBM_vs_bias;VP_IP_vs_bias", graphs)
	return "(none);" + graphs
End

Function VP_SyncBiasGraphPopup(string win)

	ControlInfo/W=$win t1_graph
	if(V_flag == 0)
		return 0
	endif
	NVAR/Z bias  = root:Macro_VP:UPS_bias_V
	string graph = ""
	if(NVAR_Exists(bias))
		graph = VP_BiasGraph(bias)
	endif
	string   graphList = VP_GraphMenuList()
	string   label     = SelectString(strlen(graph) > 0, "(none)", graph)
	variable idx       = WhichListItem(label, graphList)
	variable m         = SelectNumber(idx >= 0, 1, idx + 1)
	PopupMenu t1_graph, win=$win, mode=m, popvalue=label
	return 1
End

Function VP_BiasGraphPopProc(STRUCT WMPopupAction &pa) : PopupMenuControl

	if(pa.eventCode != 2)
		return 0
	endif
	variable bias = VP_SelectedBias()
	if(cmpstr(pa.popStr, "(none)") == 0)
		VP_LinkBiasGraph(bias, "")
	else
		VP_LinkBiasGraph(bias, pa.popStr)
		DoWindow/F $(pa.popStr)
	endif
	VP_SyncBiasGraphPopup(pa.win)
	return 0
End

// Live fitting hooks follow the toggle: on every spectrum graph when on, none when off.
// Bias-dependence and UPS-LEIPS graphs are never fitted.
Function VP_UpdateLiveHooks()

	NVAR/Z live   = root:Macro_VP:UPS_live_fit
	string graphs = WinList("*", ";", "WIN:1")
	string   graph
	variable i
	for(i = 0; i < ItemsInList(graphs); i += 1)
		graph = StringFromList(i, graphs)
		if(NVAR_Exists(live) && live && VP_IsSpectrumGraph(graph))
			SetWindow $graph, hook(VP_live)=VP_LiveFitHook
		else
			SetWindow $graph, hook(VP_live)=$""
		endif
	endfor
End

Function VP_LiveFitProc(STRUCT WMCheckboxAction &cba) : CheckBoxControl

	if(cba.eventCode == 2)
		VP_UpdateLiveHooks()
	endif
	return 0
End

Function VP_LiveFitHook(STRUCT WMWinHookStruct &s)

	if(s.eventCode == 7) // cursormoved
		VP_LiveFit(s.winName, s.cursorName)
	endif
	return 0
End

// Graph linked to tab ① (VB), ③ (LEIPS) or REELS; tab ② links per bias instead.
Function/S VP_TabGraphKey(variable tab)

	switch(tab)
		case 0:
			return "VB_graph"
		case 2:
			return "LEIPS_graph"
		case 4:
			return "REELS_graph"
		default:
			return ""
	endswitch
End

Function/S VP_TabGraph(variable tab)

	string key = VP_TabGraphKey(tab)
	if(strlen(key) == 0)
		return ""
	endif
	SVAR/Z graph = $("root:Macro_VP:" + key)
	if(!SVAR_Exists(graph) || WinType(graph) != 1)
		return ""
	endif
	return graph
End

Function VP_LinkTabGraph(variable tab, string graph)

	string key = VP_TabGraphKey(tab)
	if(strlen(key) == 0)
		return -1
	endif
	VP_ClearGraphLinks(graph)
	string/G $("root:Macro_VP:" + key) = graph
	VP_UpdateUPSLEIPSSteps()
	VP_UpdateLiveHooks()
	VP_RefreshAnalysisPanels()
	return 0
End

// Links the top graph to a tab that has no graph yet (after Calc or a new plot).
Function VP_LinkTopGraphIfNone(variable tab)

	if(strlen(VP_TabGraph(tab)) == 0 && strlen(WinName(0, 1)))
		VP_LinkTabGraph(tab, WinName(0, 1))
	endif
End

Function VP_SyncTabGraphPopups(string win)

	string controls  = "t0_graph;t2_graph;t4_graph"
	string graphList = VP_GraphMenuList()
	string control, graph, label
	variable i, idx, m
	for(i = 0; i < ItemsInList(controls); i += 1)
		control = StringFromList(i, controls)
		ControlInfo/W=$win $control
		if(V_flag != 0)
			graph = VP_TabGraph(str2num(control[1]))
			label = SelectString(strlen(graph) > 0, "(none)", graph)
			idx   = WhichListItem(label, graphList)
			m     = SelectNumber(idx >= 0, 1, idx + 1)
			PopupMenu $control, win=$win, mode=m, popvalue=label
		endif
	endfor
	VP_SyncBiasGraphPopup(win)
	VP_UpdateUPSLEIPSSteps()
End

// Tab ④ shows the linked VB and LEIPS graphs, or asks for clicks without links.
Function VP_UpdateUPSLEIPSSteps()

	string vb    = VP_TabGraph(0)
	string leips = VP_TabGraph(2)
	if(strlen(vb) && strlen(leips))
		string/G root:Macro_VP:UL_step1 = "VB graph: " + vb
		string/G root:Macro_VP:UL_step2 = "LEIPS graph: " + leips
	else
		// Without both links the graph is made from the last two clicked graphs.
		string/G root:Macro_VP:UL_step1 = "VB graph: not linked (click it first)"
		string/G root:Macro_VP:UL_step2 = "LEIPS graph: not linked (click it second)"
	endif
End

Function VP_TabGraphPopProc(STRUCT WMPopupAction &pa) : PopupMenuControl

	if(pa.eventCode != 2)
		return 0
	endif
	// A structure string member cannot be indexed directly; copy it first.
	string   control = pa.ctrlName
	variable tab     = str2num(control[1])
	if(cmpstr(pa.popStr, "(none)") == 0)
		VP_LinkTabGraph(tab, "")
	else
		VP_LinkTabGraph(tab, pa.popStr)
		DoWindow/F $(pa.popStr)
	endif
	VP_SyncTabGraphPopups(pa.win)
	return 0
End

// Buttons of the analysis panel that act on a spectrum graph. Only these bring the
// graph linked to their tab (or to the selected bias) to the front first, so the
// fit does not depend on which graph was clicked last. Controls of older saved
// panels and the LEET column of tab ③ keep acting on the top graph.
StrConstant VP_LINKED_CONTROLS = "t0_cursor;t0_edge;t0_bg;t0_calc;t0_copy;t1_cursor;t1_edge;t1_cutedge;t1_bg;t1_cutbg;t1_vbmcalc;t1_cutcalc;t1_calc;t1_copy;t2_cursor;t2_cbm;t2_bg;t2_calc;t4_cursor;t4_edge;t4_bg;t4_calc"

Function/S VP_LinkedGraphForControl(string ctrlName)

	if(WhichListItem(ctrlName, VP_LINKED_CONTROLS) < 0)
		return ""
	endif
	variable tab = str2num(ctrlName[1])
	if(tab == 1)
		NVAR/Z bias = root:Macro_VP:UPS_bias_V
		if(!NVAR_Exists(bias))
			return ""
		endif
		return VP_BiasGraph(bias)
	endif
	return VP_TabGraph(tab)
End

// Without a linked graph nothing changes and the top graph is used as before.
Function VP_FocusLinkedGraph(string ctrlName)

	string graph = VP_LinkedGraphForControl(ctrlName)
	if(strlen(graph) == 0)
		return 0
	endif
	if(cmpstr(WinName(0, 1), graph) != 0)
		DoWindow/F $graph
	endif
	return 1
End

Function VP_IsSpectrumGraph(string graph)

	if(WhichListItem(graph, "VP_Ecut_vs_bias;VP_VBM_vs_bias;VP_IP_vs_bias") >= 0)
		return 0
	endif
	return cmpstr(GetUserData(graph, "", "VP_UPSLEIPS"), "1") != 0
End

// Returns the tab owning graph (0=VB, 1=bias, 2=LEIPS, 4=REELS), or -1 if unlinked.
Function VP_LinkedTabForGraph(string graph)

	if(strlen(graph) == 0)
		return -1
	endif
	if(cmpstr(VP_TabGraph(0), graph) == 0)
		return 0
	endif
	if(numtype(VP_BiasForGraph(graph)) == 0)
		return 1
	endif
	if(cmpstr(VP_TabGraph(2), graph) == 0)
		return 2
	endif
	if(cmpstr(VP_TabGraph(4), graph) == 0)
		return 4
	endif
	return -1
End

// True when at least one cut-off cursor (E-H) is placed on graph.
Function VP_HasCutoffCursors(string graph)

	string names = "E;F;G;H"
	variable i
	for(i = 0; i < ItemsInList(names); i += 1)
		if(strlen(CsrInfo($(StringFromList(i, names)), graph)) > 0)
			return 1
		endif
	endfor
	return 0
End

// Refits the pair of the moved cursor and recalculates the result for the graph's link
// (or the open tab when unlinked): ① 0 V VBM, ② bias VBM / cut-off / IP, ③ EA, REELS Eg.
// Incomplete states (a missing cursor or background) are skipped without dialogs.
Function VP_LiveFit(string graph, string cursorName)

	NVAR/Z live = root:Macro_VP:UPS_live_fit
	if(!NVAR_Exists(live) || !live || cmpstr(WinName(0, 1), graph) != 0)
		return 0
	endif
	variable pair = floor(WhichListItem(cursorName, "A;B;C;D;E;F;G;H") / 2)
	if(pair < 0)
		return 0
	endif
	variable ownerTab = VP_LinkedTabForGraph(graph)
	variable tab      = (ownerTab >= 0) ? ownerTab : NumVarOrDefault("root:Macro_VP:VP_panel_tab", 1)
	if(ownerTab < 0 && VP_IsLEETGraph(graph))
		return VP_LiveFitLEETPeak(pair)
	endif
	if((tab != 1 && pair > 1) || tab == 3)
		return 0
	endif
	// REELS background (cursors C/D) is fitted manually (supports Shift+flat) and not live-updated.
	if(tab == 4 && pair != 0)
		return 0
	endif
	string linked = VP_TabGraph(tab)
	if(tab == 2)
		// LEET graph: A/B bracket the LEET(der) peak, which takes the Gaussian fit.
		if(VP_IsLEETGraph(graph))
			return VP_LiveFitLEETPeak(pair)
		endif
		// Linear CBM edge and background only on the LEIPS vs E_vac graph.
		if(cmpstr(linked, graph) != 0 && cmpstr(GetUserData(graph, "", "VP_role"), "LEIPS") != 0)
			return 0
		endif
	elseif(tab != 1 && strlen(linked) && cmpstr(linked, graph) != 0)
		return 0
	endif
	variable bias = NaN
	if(tab == 1)
		bias = VP_BiasForGraph(graph)
		if(numtype(bias))
			NVAR/Z selected = root:Macro_VP:UPS_bias_V
			if(!NVAR_Exists(selected) || VP_BiasRow(selected, 0) < 0)
				return 0
			endif
			// Do not overwrite a bias linked to another graph, or hijack a graph without cut-off cursors (e.g. 0 V VB).
			string selectedGraph = VP_BiasGraph(selected)
			if(strlen(selectedGraph) && cmpstr(selectedGraph, graph) != 0)
				return 0
			endif
			string role = GetUserData(graph, "", "VP_role")
			if(cmpstr(role, "LEET") == 0 || cmpstr(role, "LEIPS") == 0 || !VP_HasCutoffCursors(graph))
				return 0
			endif
			bias = selected
		endif
	endif
	// Incomplete states are skipped before any call that would show an Abort dialog:
	// a caught Abort still displays its message (e.g. while Put cursors places A-H).
	if(!VP_LiveCanFit(pair))
		return 0
	endif
	variable calcKind = 1
	switch(tab)
		case 1:
			calcKind = SelectNumber(pair <= 1, 2, 1)
			break
		case 2:
			calcKind = 3
			break
		case 4:
			calcKind = 4
			break
		default:
			calcKind = 1
			break
	endswitch
	variable status = 0
	try
		if(tab == 4)
			fit_UPS_base("", "", pair + 1, label = "REELS"); AbortOnRTE
		else
			fit_UPS_base("", "", pair + 1); AbortOnRTE
		endif
		if(VP_LiveCanCalc(calcKind))
			switch(tab)
				case 0: // VB at 0 V
					VP_CalcVBM0(quiet = 1); AbortOnRTE
					break
				case 1: // biased UPS
					VP_CalcBiasEdgeFor(bias, calcKind, 1); AbortOnRTE
					break
				default: // LEIPS EA, REELS band gap
					calc_VBM_or_Ecutoff_or_EA(calcKind, quiet = 1); AbortOnRTE
					break
			endswitch
			status = 1
		endif
	catch
		variable error = GetRTError(1)
	endtry
	if(status && tab != 1 && strlen(linked) == 0)
		VP_LinkTabGraph(tab, graph)
	endif
	if(tab == 1)
		VP_LabelBiasIP(graph, bias)
		variable/G root:Macro_VP:UPS_bias_V = bias
		VP_RefreshBiasDisplay()
		VP_RefreshAnalysisPanels()
	endif
	return status
End

// The combined LEET graph, or any graph whose cursor A sits on a LEET derivative.
Function VP_IsLEETGraph(string graph)

	if(cmpstr(GetUserData(graph, "", "VP_role"), "LEET") == 0)
		return 1
	endif
	WAVE/Z onA = CsrWaveRef(A, graph)
	return WaveExists(onA) && StringMatch(NameOfWave(onA), "*_der_*")
End

// Gaussian LEET(der) peak from cursors A and B, then E_peak and E_vac.
Function VP_LiveFitLEETPeak(variable pair)

	variable p1, p2
	if(pair != 0 || VP_ValidateCursors("A", "B", 5, p1, p2) < 0)
		return 0
	endif
	variable status = 0
	try
		status = (fitgauss_forEvac_VP(quiet = 1) == 0); AbortOnRTE
	catch
		variable error = GetRTError(1)
	endtry
	return status
End

// The pair of the moved cursor can be fitted: both cursors on one measured trace.
Function VP_LiveCanFit(variable pair)

	string first  = StringFromList(pair, "A;C;E;G")
	string second = StringFromList(pair, "B;D;F;H")
	variable p1, p2
	if(VP_ValidateCursors(first, second, 3, p1, p2) < 0)
		return 0
	endif
	WAVE/Z source = CsrWaveRef($first)
	return WaveExists(source) && cmpstr(StringByKey("VP_output", note(source), "=", ";"), "fit_curve") != 0
End

// Same checks as calc_VBM_or_Ecutoff_or_EA(kind) makes before it would abort:
// edge and background of the cursor source, one X source, and an intersection.
Function VP_LiveCanCalc(variable kind)

	WAVE/Z source = VP_ResultSource(kind)
	if(!WaveExists(source))
		return 0
	endif
	DFREF    folder   = GetWavesDataFolderDFR(source)
	string   suffix   = SelectString(kind == 2, "VBM", "Ecut")
	WAVE/Z   edge     = folder:$("coef_edge_" + suffix)
	WAVE/Z   bg       = folder:$("coef_BG_" + suffix)
	variable edgeKind = SelectNumber(kind == 2, 1, 3)
	variable bgKind   = SelectNumber(kind == 2, 2, 4)
	if(!VP_CoefMatches(edge, source, edgeKind) || !VP_CoefMatches(bg, source, bgKind))
		return 0
	endif
	if(cmpstr(StringByKey("VP_xsource", note(edge), "=", ";"), StringByKey("VP_xsource", note(bg), "=", ";")) != 0)
		return 0
	endif
	return numtype(VP_Intersection(edge, bg)) == 0
End

// Bias tabs of every open analysis panel follow the selected bias.
Function VP_RefreshAnalysisPanels()

	string panels = WinList("*", ";", "WIN:64")
	string   panel
	variable i
	for(i = 0; i < ItemsInList(panels); i += 1)
		panel = StringFromList(i, panels)
		ControlInfo/W=$panel t1_biastabs
		if(V_flag != 0)
			VP_RefreshBiasTabs(panel)
			VP_SyncTabGraphPopups(panel)
		endif
	endfor
End

Function VP_BiasTabProc(STRUCT WMTabControlAction &tca) : TabControl

	if(tca.eventCode == 2)
		WAVE biasW = root:Macro_VP:UPS_bias:Bias_V
		if(tca.tab < numpnts(biasW))
			VP_SelectBias(biasW[tca.tab])
			string graph = VP_BiasGraph(biasW[tca.tab])
			if(strlen(graph))
				DoWindow/F $graph
			endif
			VP_SyncBiasGraphPopup(tca.win)
		endif
	endif
	return 0
End

// Ordinary least squares on finite pairs.
// result = {intercept, slope, sigma(intercept), points, sigma(slope)}
// 1 point: its value, no slope. 2 points: the line through them, no sigma.
// Equal biases give their mean without a slope.
Function VP_LinearExtrapolate(WAVE sourceY, WAVE sourceX, WAVE result)

	Redimension/D/N=5 result
	result = NaN
	Make/FREE/D/N=0 fitY, fitX
	variable n = VP_FinitePairs(sourceY, sourceX, fitY, fitX)
	result[3] = n
	if(n < 1)
		return -1
	endif
	variable meanX = mean(fitX)
	variable meanY = mean(fitY)
	Make/FREE/D/N=(n) work = (fitX[p] - meanX)^2
	variable sxx = sum(work)
	if(n == 1 || sxx <= (1e-12 * n * max(1, meanX^2)))
		result[0] = meanY
		return 0
	endif
	work = (fitX[p] - meanX) * (fitY[p] - meanY)
	variable slope     = sum(work) / sxx
	variable intercept = meanY - slope * meanX
	result[0] = intercept
	result[1] = slope
	if(n > 2)
		work = (fitY[p] - (intercept + slope * fitX[p]))^2
		variable variance = sum(work) / (n - 2)
		result[2] = sqrt(variance * (1 / n + meanX^2 / sxx))
		result[4] = sqrt(variance / sxx)
	endif
	return 0
End

// draw=0 recomputes without touching windows, so the graph order used by
// the UPS-LEIPS graph is preserved.
// Recomputes IP(0 V) from the bias table without drawing; NaN when no bias has an IP.
Function VP_RefreshIP0()

	VP_InvalidateIP0()
	VP_UpdateBiasIP()
	WAVE biasW = root:Macro_VP:UPS_bias:Bias_V
	WAVE ipW   = root:Macro_VP:UPS_bias:IP_bias
	Make/O/D/N=5 root:Macro_VP:UPS_bias:IP_bias_fit_coef
	WAVE     result = root:Macro_VP:UPS_bias:IP_bias_fit_coef
	variable status = VP_LinearExtrapolate(ipW, biasW, result)
	if(status == 0)
		Note/K result, "VP_kind=IP_vs_bias;VP_hv=" + num2str(VP_UPS_hv) + ";VP_columns=intercept,slope,sigma_intercept,points,sigma_slope;"
		variable/G root:Macro_VP:IP0_UPS       = result[0]
		variable/G root:Macro_VP:IP0_UPS_sigma = result[2]
		variable/G root:Macro_VP:IP0_UPS_slope = result[1]
		variable/G root:Macro_VP:VP_IP0_valid  = 1
	endif
	VP_UpdateBiasGraphs()
	VP_AutoFillUPSLEIPS()
	return status
End

// draw=0 recomputes without touching windows, so the graph order used by
// the UPS-LEIPS graph is preserved.
Function VP_ExtrapolateBiasIP(variable draw)

	if(VP_RefreshIP0() < 0)
		Abort "No bias has an IP yet. Calculate the VBM and the cut-off of at least one biased spectrum."
	endif
	WAVE result = root:Macro_VP:UPS_bias:IP_bias_fit_coef
	NVAR ip0    = root:Macro_VP:IP0_UPS
	NVAR sigma  = root:Macro_VP:IP0_UPS_sigma
	NVAR slope  = root:Macro_VP:IP0_UPS_slope
	if(draw)
		if(numtype(slope))
			printf "IP(0 V) = %.3f eV  (%d point(s) at one bias: no extrapolation)\r", ip0, result[3]
		elseif(numtype(sigma))
			printf "IP(0 V) = %.3f eV  (line through 2 biases, slope %.4f eV/V, no σ)\r", ip0, slope
		else
			printf "IP(0 V) = %.3f ± %.3f eV  (linear fit of %d biases, slope %.4f eV/V)\r", ip0, sigma, result[3], slope
		endif
		VP_DrawBiasGraphs(result)
	endif
	return ip0
End

// The three bias-dependence graphs of v8.3.8: E_cut-off, E_VBM and IP vs bias.
Function VP_DrawBiasGraphs(WAVE ipResult)

	WAVE biasW = root:Macro_VP:UPS_bias:Bias_V
	WAVE ecutW = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE vbmW  = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE ipW   = root:Macro_VP:UPS_bias:IP_bias
	Make/FREE/D/N=5 result
	VP_LinearExtrapolate(ecutW, biasW, result)
	VP_DrawBiasGraph("VP_Ecut_vs_bias", ecutW, result, 1)
	VP_LinearExtrapolate(vbmW, biasW, result)
	VP_DrawBiasGraph("VP_VBM_vs_bias", vbmW, result, 2)
	VP_DrawBiasGraph("VP_IP_vs_bias", ipW, ipResult, 3)
End

// kind 1 = cut-off, 2 = VBM, 3 = IP; axis ranges and markers follow make_graph_*_vs_Bias.
Function VP_DrawBiasGraph(string graph, WAVE values, WAVE result, variable kind)

	DFREF    folder  = root:Macro_VP:UPS_bias
	WAVE     biasW   = folder:Bias_V
	string   name    = NameOfWave(values)
	string   fitName = "fit_" + name
	variable xmax    = SelectNumber(kind == 1, 2, 0)
	variable minVal  = WaveMin(biasW)
	variable maxVal  = WaveMax(biasW)
	variable xmin    = numtype(minVal) ? -12 : min(-12, floor(minVal) - 1)
	if(numtype(maxVal) == 0)
		xmax = max(xmax, ceil(maxVal) + 1)
	endif
	Make/O/D/N=2 folder:$fitName
	WAVE fit = folder:$fitName
	SetScale/I x, xmin, xmax, "V", fit
	DoWindow/K $graph
	STRUCT Rect slot
	VP_GraphSlot(kind, 2, slot)
	string titles = "E_cut-off vs bias;E_VBM vs bias;IP vs bias"
	Display/N=$graph/W=(slot.left, slot.top, slot.right, slot.bottom) values vs biasW as StringFromList(kind - 1, titles)
	AppendToGraph fit
	if(kind == 2)
		VP_SyncVBM0Marker()
	endif
	ModifyGraph margin(left)=48, margin(bottom)=42, expand=-1, gfSize=13, width=226.772
	ModifyGraph height=170.079
	ModifyGraph mode($name)=3, marker($name)=19
	ModifyGraph tick=2, mirror=1, nticks=10
	Label bottom, "Applied Bias\\f02 E\\B\\f00bias\\M / V"
	switch(kind)
		case 1:
			Label left, "Binding energy  of \\f02E\\B\\f00cut-off\\M / eV"
			SetAxis left, *, 20
			break
		case 2:
			Label left, "Binding energy of \\f02E\\B\\f00VBM\\M / eV"
			SetAxis/A left
			break
		default:
			Label left, "Ionization potential (IP) / eV"
			SetAxis left, 2, 10
			break
	endswitch
	SetAxis bottom, xmin, xmax
	SVAR/Z sample = root:Macro_VP:UPS_analysis:sample_name
	if(SVAR_Exists(sample))
		TextBox/C/N=text_sample_name/F=0/B=1/A=LC/X=5.00/Y=40.00 sample
	endif
	VP_SetBiasFit(graph, values, result)
End

// Fit line and "y = ax + b eV" of an existing bias graph; the window and its axes are kept.
Function VP_SetBiasFit(string graph, WAVE values, WAVE result)

	WAVE/Z fit   = $("root:Macro_VP:UPS_bias:fit_" + NameOfWave(values))
	WAVE/Z biasW = root:Macro_VP:UPS_bias:Bias_V
	if(WaveExists(fit))
		if(WaveExists(biasW) && numpnts(biasW) > 0)
			variable curLo  = pnt2x(fit, 0)
			variable curHi  = pnt2x(fit, numpnts(fit) - 1)
			variable minVal = WaveMin(biasW)
			variable maxVal = WaveMax(biasW)
			if(numtype(minVal) == 0 && numtype(maxVal) == 0)
				variable newLo = min(curLo, floor(minVal) - 1)
				variable newHi = max(curHi, ceil(maxVal) + 1)
				if(newLo < curLo || newHi > curHi)
					SetScale/I x, newLo, newHi, "V", fit
				endif
			endif
		endif
		fit = numtype(result[1]) ? NaN : (result[0] + result[1] * x)
	endif
	if(numtype(result[1]))
		if(WhichListItem("text_fit", AnnotationList(graph)) >= 0)
			TextBox/W=$graph/K/N=text_fit
		endif
		return 0
	endif
	string text = "y = " + num2str_for_VP(result[1], "%.3f") + "x " + SelectString(result[0] < 0, "+ ", "- ") + num2str_for_VP(abs(result[0]), "%.3f") + " eV"
	TextBox/W=$graph/C/N=text_fit/F=0/A=MC/X=9.25/Y=-32.94 text
	return 1
End

// Keeps the 1-point 0 V VB marker wave in sync with VBM_0V (NaN when unset).
// Plotted on VP_VBM_vs_bias as a separate trace and never included in the linear fit.
Function VP_SyncVBM0Marker()

	NewDataFolder/O root:Macro_VP
	NewDataFolder/O root:Macro_VP:UPS_bias
	if(!WaveExists(root:Macro_VP:UPS_bias:Bias_0V))
		Make/D/N=1 root:Macro_VP:UPS_bias:Bias_0V = 0
	endif
	if(!WaveExists(root:Macro_VP:UPS_bias:EVBM_0V_bias))
		Make/D/N=1 root:Macro_VP:UPS_bias:EVBM_0V_bias = NaN
	endif
	WAVE bias0W = root:Macro_VP:UPS_bias:Bias_0V
	WAVE vbm0W  = root:Macro_VP:UPS_bias:EVBM_0V_bias
	if(numpnts(bias0W) != 1)
		Redimension/N=1 bias0W
	endif
	if(numpnts(vbm0W) != 1)
		Redimension/N=1 vbm0W
	endif
	bias0W[0] = 0
	if(VP_VBM0Ready())
		NVAR vbm0 = root:Macro_VP:VBM_0V
		vbm0W[0] = vbm0
	else
		vbm0W[0] = NaN
	endif
	if(WinType("VP_VBM_vs_bias") == 1)
		string trace = VP_TraceOfWave("VP_VBM_vs_bias", vbm0W)
		if(strlen(trace) == 0)
			AppendToGraph/W=VP_VBM_vs_bias vbm0W vs bias0W
			trace = VP_TraceOfWave("VP_VBM_vs_bias", vbm0W)
		endif
		if(strlen(trace))
			ModifyGraph/W=VP_VBM_vs_bias mode($trace)=3, marker($trace)=5, opaque($trace)=1, msize($trace)=4, rgb($trace)=(1, 16019, 65535)
		endif
	endif
	return 0
End

// Called whenever the bias table changes: open bias graphs follow without being redrawn.
Function VP_UpdateBiasGraphs()

	if(!DataFolderExists("root:Macro_VP:UPS_bias"))
		return 0
	endif
	WAVE biasW = root:Macro_VP:UPS_bias:Bias_V
	WAVE ecutW = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE vbmW  = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE ipW   = root:Macro_VP:UPS_bias:IP_bias
	Make/FREE/D/N=5 result
	if(WinType("VP_Ecut_vs_bias") == 1)
		VP_LinearExtrapolate(ecutW, biasW, result)
		VP_SetBiasFit("VP_Ecut_vs_bias", ecutW, result)
	endif
	if(WinType("VP_VBM_vs_bias") == 1)
		VP_LinearExtrapolate(vbmW, biasW, result)
		VP_SetBiasFit("VP_VBM_vs_bias", vbmW, result)
		VP_SyncVBM0Marker()
	endif
	if(WinType("VP_IP_vs_bias") == 1)
		VP_LinearExtrapolate(ipW, biasW, result)
		VP_SetBiasFit("VP_IP_vs_bias", ipW, result)
	endif
	return 1
End

// Sample name label of every open bias graph.
Function VP_UpdateBiasGraphLabels()

	SVAR/Z sample = root:Macro_VP:UPS_analysis:sample_name
	if(!SVAR_Exists(sample))
		return 0
	endif
	string graphs = "VP_Ecut_vs_bias;VP_VBM_vs_bias;VP_IP_vs_bias"
	string   graph
	variable i
	for(i = 0; i < ItemsInList(graphs); i += 1)
		graph = StringFromList(i, graphs)
		if(WinType(graph) == 1)
			TextBox/W=$graph/C/N=text_sample_name/F=0/B=1/A=LC/X=5.00/Y=40.00 sample
		endif
	endfor
	return 1
End

Function VP_ShowBiasTable()

	VP_UpdateBiasIP()
	if(WinType("VP_bias_table") == 2)
		DoWindow/F VP_bias_table
		return 0
	endif
	DFREF folder = root:Macro_VP:UPS_bias
	Edit/N=VP_bias_table/W=(5, 53, 610, 253) folder:Bias_V, folder:EVBM_bias, folder:Ecut_bias, folder:IP_bias, folder:EVBM_source, folder:Ecut_source, folder:Graph_name as "UPS bias table"
End

// Tab ①: the 0 V VBM is kept apart from the VBM of biased spectra.
Function VP_CalcVBM0([variable quiet])

	calc_VBM_or_Ecutoff_or_EA(1, quiet = !ParamIsDefault(quiet) && quiet)
	NVAR       vbm                         = root:Macro_VP:VBM_UPS
	SVAR       source                      = root:Macro_VP:VP_VBM_source
	variable/G root:Macro_VP:VBM_0V        = vbm
	variable/G root:Macro_VP:VP_VBM0_valid = 1
	string/G   root:Macro_VP:VBM_0V_source = source
	VP_LinkTopGraphIfNone(0)
	VP_SyncVBM0Marker()
	VP_AutoFillUPSLEIPS()
End

Function VP_SelectedBias()

	NVAR/Z bias = root:Macro_VP:UPS_bias_V
	if(!NVAR_Exists(bias) || VP_BiasRow(bias, 0) < 0)
		Abort "Select a bias tab first."
	endif
	return bias
End

// Tab ②: kind 1 = Calc VBM, kind 2 = Calc Cut-off, stored in the selected bias tab.
Function VP_CalcBiasEdge(variable kind)

	VP_CalcBiasEdgeFor(VP_SelectedBias(), kind, 0)
End

// The top graph is linked to the bias when the bias has no graph yet.
Function VP_CalcBiasEdgeFor(variable bias, variable kind, variable quiet)

	calc_VBM_or_Ecutoff_or_EA(kind, quiet = quiet)
	NVAR value  = $("root:Macro_VP:" + SelectString(kind == 1, "Ecutoff_UPS", "VBM_UPS"))
	SVAR source = $("root:Macro_VP:" + SelectString(kind == 1, "VP_Ecut_source", "VP_VBM_source"))
	VP_SetBiasEdge(bias, kind, value, source)
	if(strlen(VP_BiasGraph(bias)) == 0 && strlen(WinName(0, 1)))
		VP_LinkBiasGraph(bias, WinName(0, 1))
	endif
End

// E_VBM, E_cut-off, IP and V_bias labels on a spectrum graph, as calc_IP_VP draws them.
Function VP_LabelBiasIP(string graph, variable bias)

	variable row = VP_BiasRow(bias, 0)
	if(row < 0 || WinType(graph) != 1)
		return -1
	endif
	WAVE vbmW  = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE ecutW = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE ipW   = root:Macro_VP:UPS_bias:IP_bias
	if(numtype(ipW[row]))
		return -1
	endif
	TextBox/W=$graph/C/N=label_VBM/F=0/A=RC/X=4.0/Y=40.00/B=1 "\\f02E\\f00\\BVBM\\M = " + num2str(vbmW[row]) + " eV"
	TextBox/W=$graph/C/N=label_Ecutoff/F=0/A=RC/X=4.0/Y=29/B=1 "\\f02E\\f00\\Bcut-off\\M = " + num2str(ecutW[row]) + " eV"
	TextBox/W=$graph/C/N=label_IP/F=0/A=RC/X=4.0/Y=18.5/B=1 "IP = " + num2str(ipW[row]) + " eV"
	TextBox/W=$graph/C/N=label_bias/F=0/A=RC/X=4.0/Y=8/B=1 "\\f02V\\f00\\Bbias\\M = " + num2str(bias) + " V"
	return 0
End

// Tab ②: IP of the selected bias, labelled on the top graph as calc_IP_VP does.
Function VP_CalcBiasIP()

	variable bias = VP_SelectedBias()
	variable row  = VP_BiasRow(bias, 0)
	VP_UpdateBiasIP()
	WAVE   vbmW  = root:Macro_VP:UPS_bias:EVBM_bias
	WAVE   ecutW = root:Macro_VP:UPS_bias:Ecut_bias
	WAVE   ipW   = root:Macro_VP:UPS_bias:IP_bias
	WAVE/T vbmS  = root:Macro_VP:UPS_bias:EVBM_source
	WAVE/T ecutS = root:Macro_VP:UPS_bias:Ecut_source
	if(numtype(vbmW[row]) || numtype(ecutW[row]))
		Abort "Calculate both the VBM (cursors A–D) and the cut-off (cursors E–H) in this bias tab."
	endif
	if(cmpstr(vbmS[row], ecutS[row]) != 0)
		Abort "The VBM and the cut-off of this bias come from different spectra. Recalculate one of them."
	endif
	variable/G root:Macro_VP:VBM_UPS     = vbmW[row]
	variable/G root:Macro_VP:Ecutoff_UPS = ecutW[row]
	variable/G root:Macro_VP:IP_UPS      = ipW[row]
	variable/G root:Macro_VP:VP_IP_valid = 1
	printf "IP(%g V) = hν − (Ecutoff − EVBM) = %.2f − (%.4f − %.4f) = %.4f eV\r", bias, VP_UPS_hv, ecutW[row], vbmW[row], ipW[row]
	if(strlen(WinName(0, 1)))
		VP_LabelBiasIP(WinName(0, 1), bias)
	endif
	VP_RefreshBiasDisplay()
	return 0
End

Function VP_FillUPSLEIPS()

	if(!VP_VBM0Ready())
		Abort "Calculate the VBM of the 0 V valence band spectrum (tab ①) first."
	endif
	VP_ExtrapolateBiasIP(0)
	NVAR vbm0    = root:Macro_VP:VBM_0V
	NVAR ip0     = root:Macro_VP:IP0_UPS
	NVAR vbmUL   = root:Macro_VP:EF_minus_EVBM_UPSLEIPS
	NVAR ipUL    = root:Macro_VP:IP_UPSLEIPS
	NVAR eaUL    = root:Macro_VP:EA_UPSLEIPS
	NVAR eaLEIPS = root:Macro_VP:EA_LEIPS
	vbmUL = vbm0
	ipUL  = ip0
	NVAR/Z eaValid = root:Macro_VP:VP_EA_valid
	if(NVAR_Exists(eaValid) && eaValid == 1 && numtype(eaLEIPS) == 0)
		eaUL = eaLEIPS
	else
		Print "EA has not been calculated in tab ③; the EA field was left unchanged."
	endif
	VP_UpdateUPSLEIPSGraph()
End

Function ButtonProc_VBM0_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	VP_CalcVBM0()
End

Function ButtonProc_bias_VBM_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	VP_CalcBiasEdge(1)
End

Function ButtonProc_bias_cutoff_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	VP_CalcBiasEdge(2)
End

Function ButtonProc_bias_IP_VP(string ctrlName) : ButtonControl

	VP_FocusLinkedGraph(ctrlName)
	VP_CalcBiasIP()
End

Function ButtonProc_add_bias_VP(STRUCT WMButtonAction &ba) : ButtonControl

	if(ba.eventCode != 2)
		return 0
	endif
	NVAR/Z bias = root:Macro_VP:UPS_new_bias
	if(!NVAR_Exists(bias) || numtype(bias))
		Abort "Enter the new bias (V) first."
	endif
	VP_BiasRow(bias, 1)
	VP_SelectBias(bias)
	VP_RefreshBiasTabs(ba.win)
	return 0
End

Function ButtonProc_remove_bias_VP(STRUCT WMButtonAction &ba) : ButtonControl

	if(ba.eventCode != 2)
		return 0
	endif
	variable bias = VP_SelectedBias()
	DoAlert 1, "Remove the " + num2str(bias) + " V tab and its values?"
	if(V_flag != 1)
		return 0
	endif
	if(VP_RemoveBias(bias) < 0)
		Abort "At least one bias tab is needed."
	endif
	VP_RefreshBiasTabs(ba.win)
	return 0
End

Function ButtonProc_bias_table_VP(string ctrlName) : ButtonControl

	VP_ShowBiasTable()
End

Function ButtonProc_bias_clear_VP(string ctrlName) : ButtonControl

	DoAlert 1, "Clear the VBM, cut-off and IP of every bias? The bias tabs are kept."
	if(V_flag == 1)
		VP_ClearBiasValues()
	endif
End

Function ButtonProc_bias_extrap_VP(string ctrlName) : ButtonControl

	VP_ExtrapolateBiasIP(1)
End

Function ButtonProc_fill_UPSLEIPS_VP(string ctrlName) : ButtonControl

	VP_FillUPSLEIPS()
End

// ============================================================
// Cursor A-B EF fitting interface
// Requires fit functions already defined:
//   EFStep_KE(w, x)
//   EFStep_BE(w, x)
//
// Coefficients:
//   coef[0] = constant background
//   coef[1] = linear background slope
//   coef[2] = edge amplitude
//   coef[3] = EF position
//   coef[4] = Gaussian sigma
// ============================================================

// For kinetic-energy axis:
// occupied side is lower KE than EF, so intensity drops at high KE.
Function EFStep_KE(WAVE w, variable x) : FitFunc

	variable sigma    = max(abs(w[4]), 1e-12)
	variable bg       = w[0] + w[1] * (x - w[3])
	variable stepPart = 0.5 * w[2] * erfc((x - w[3]) / (sqrt(2) * sigma))

	return bg + stepPart
End

// For binding-energy axis:
// occupied side is higher BE than EF, so intensity rises at high BE.
Function EFStep_BE(WAVE w, variable x) : FitFunc

	variable sigma    = max(abs(w[4]), 1e-12)
	variable bg       = w[0] + w[1] * (x - w[3])
	variable stepPart = 0.5 * w[2] * erfc(-(x - w[3]) / (sqrt(2) * sigma))

	return bg + stepPart
End

// ------------------------------
// Fit EF using cursor A-B on KE axis
// ------------------------------
Function FitEF_KE_AB(string name_savedata, string name_of_coef, variable hv)

	variable checkedP1, checkedP2
	if(VP_ValidateCursors("A", "B", 6, checkedP1, checkedP2) < 0)
		Abort "EF fitting requires at least six finite points on the same source Y/X trace."
	endif
	DFREF data_folder

	WAVE/Z Ywave  = CsrWaveRef(A)
	WAVE/Z YwaveB = CsrWaveRef(B)

	if(!WaveExists(Ywave) || !WaveExists(YwaveB))
		Abort "Cursor A and B must be placed on the graph."
	endif

	if(!WaveRefsEqual(Ywave, YwaveB))
		Abort "Cursor A and B must be placed on the same wave."
	endif
	if(cmpstr(StringByKey("VP_output", note(Ywave), "=", ";"), "fit_curve") == 0)
		Abort "The cursors are on a fit curve. Put them on the measured spectrum."
	endif

	data_folder = GetWavesDataFolderDFR(Ywave)

	variable p1 = pcsr(A)
	variable p2 = pcsr(B)

	if(p2 < p1)
		variable ptmp = p1
		p1 = p2
		p2 = ptmp
	endif

	variable has_x_wave = 0
	if(WaveExists(CsrXWaveRef(A)))
		WAVE Xwave = CsrXWaveRef(A)
		has_x_wave = 1
	endif

	variable x1, x2
	if(has_x_wave)
		x1 = Xwave[p1]
		x2 = Xwave[p2]
	else
		x1 = pnt2x(Ywave, p1)
		x2 = pnt2x(Ywave, p2)
	endif

	variable xMin = min(x1, x2)
	variable xMax = max(x1, x2)

	WaveStats/Q/R=[p1, p2] Ywave
	variable yMin = V_min
	variable yMax = V_max

	Make/FREE/D/N=5 wave_coef

	wave_coef[0] = yMin
	wave_coef[1] = 0
	wave_coef[2] = yMax - yMin
	wave_coef[3] = (xMin + xMax) / 2
	wave_coef[4] = 0.10

	variable V_fitError      = 0
	variable V_fitQuitReason = 0
	if(has_x_wave)
		FuncFit/Q EFStep_KE, wave_coef, Ywave[p1, p2]/X=Xwave
	else
		FuncFit/Q EFStep_KE, wave_coef, Ywave[p1, p2]
	endif

	if(V_fitError || V_fitQuitReason || numtype(wave_coef[3]) || numtype(wave_coef[4]) || wave_coef[4] == 0)
		Abort "EF fit failed; no EF result was published."
	endif

	Duplicate/O wave_coef, data_folder:$(name_of_coef)
	Note/K data_folder:$(name_of_coef), "VP_source=" + GetWavesDataFolder(Ywave, 2) + ";VP_kind=FitEF_KE_AB;"
	variable nFit = 400
	string   fitY = VP_SuffixedName(name_savedata, "")
	if(strlen(fitY) > 253)
		fitY = fitY[0, 252]
	endif
	string fitX = fitY + "_x"
	Make/D/O/N=(nFit) data_folder:$(fitY)
	Make/D/O/N=(nFit) data_folder:$(fitX)

	WAVE wave_fit   = data_folder:$(fitY)
	WAVE wave_fit_x = data_folder:$(fitX)

	wave_fit_x = xMin + p * (xMax - xMin) / (nFit - 1)
	wave_fit   = EFStep_KE(wave_coef, wave_fit_x[p])
	Note/K wave_fit, "VP_source=" + GetWavesDataFolder(Ywave, 2) + ";VP_kind=FitEF_KE_AB;VP_output=fit_curve;"

	string fitTrace = VP_TraceOfWave("", wave_fit)
	if(strlen(fitTrace) == 0)
		AppendToGraph wave_fit vs wave_fit_x
		fitTrace = VP_TraceOfWave("", wave_fit)
		if(strlen(fitTrace))
			ModifyGraph rgb($fitTrace)=(1, 16019, 65535)
		endif
	endif

	variable EFpos       = wave_coef[3]
	variable sigma       = abs(wave_coef[4])
	variable fwhm        = 2.35482 * sigma
	variable phiAnalyzer = hv - EFpos

	Print "===== EF fit result, cursor A-B, KE axis ====="
	Print "EF position = ", EFpos, " eV"
	Print "Gaussian sigma = ", sigma, " eV"
	Print "Gaussian FWHM = ", fwhm, " eV"
	Print "If x-axis is raw KE:"
	Print "Phi_analyzer = hv - EF = ", phiAnalyzer, " eV"

	return 1
End

// ------------------------------
// Fit EF using cursor A-B on BE axis
// ------------------------------
Function FitEF_BE_AB(string name_savedata, string name_of_coef)

	variable checkedP1, checkedP2
	if(VP_ValidateCursors("A", "B", 6, checkedP1, checkedP2) < 0)
		Abort "EF fitting requires at least six finite points on the same source Y/X trace."
	endif
	DFREF data_folder

	WAVE/Z Ywave  = CsrWaveRef(A)
	WAVE/Z YwaveB = CsrWaveRef(B)

	if(!WaveExists(Ywave) || !WaveExists(YwaveB))
		Abort "Cursor A and B must be placed on the graph."
	endif

	if(!WaveRefsEqual(Ywave, YwaveB))
		Abort "Cursor A and B must be placed on the same wave."
	endif
	if(cmpstr(StringByKey("VP_output", note(Ywave), "=", ";"), "fit_curve") == 0)
		Abort "The cursors are on a fit curve. Put them on the measured spectrum."
	endif

	data_folder = GetWavesDataFolderDFR(Ywave)

	variable p1 = pcsr(A)
	variable p2 = pcsr(B)

	if(p2 < p1)
		variable ptmp = p1
		p1 = p2
		p2 = ptmp
	endif

	variable has_x_wave = 0
	if(WaveExists(CsrXWaveRef(A)))
		WAVE Xwave = CsrXWaveRef(A)
		has_x_wave = 1
	endif

	variable x1, x2
	if(has_x_wave)
		x1 = Xwave[p1]
		x2 = Xwave[p2]
	else
		x1 = pnt2x(Ywave, p1)
		x2 = pnt2x(Ywave, p2)
	endif

	variable xMin = min(x1, x2)
	variable xMax = max(x1, x2)

	WaveStats/Q/R=[p1, p2] Ywave
	variable yMin = V_min
	variable yMax = V_max

	Make/FREE/D/N=5 wave_coef

	wave_coef[0] = yMin
	wave_coef[1] = 0
	wave_coef[2] = yMax - yMin
	wave_coef[3] = (xMin + xMax) / 2
	wave_coef[4] = 0.10

	variable V_fitError      = 0
	variable V_fitQuitReason = 0
	if(has_x_wave)
		FuncFit/Q EFStep_BE, wave_coef, Ywave[p1, p2]/X=Xwave
	else
		FuncFit/Q EFStep_BE, wave_coef, Ywave[p1, p2]
	endif

	if(V_fitError || V_fitQuitReason || numtype(wave_coef[3]) || numtype(wave_coef[4]) || wave_coef[4] == 0)
		Abort "EF fit failed; no EF result was published."
	endif

	Duplicate/O wave_coef, data_folder:$(name_of_coef)
	Note/K data_folder:$(name_of_coef), "VP_source=" + GetWavesDataFolder(Ywave, 2) + ";VP_kind=FitEF_BE_AB;"
	variable nFit = 400
	string   fitY = VP_SuffixedName(name_savedata, "")
	if(strlen(fitY) > 253)
		fitY = fitY[0, 252]
	endif
	string fitX = fitY + "_x"
	Make/D/O/N=(nFit) data_folder:$(fitY)
	Make/D/O/N=(nFit) data_folder:$(fitX)

	WAVE wave_fit   = data_folder:$(fitY)
	WAVE wave_fit_x = data_folder:$(fitX)

	wave_fit_x = xMin + p * (xMax - xMin) / (nFit - 1)
	wave_fit   = EFStep_BE(wave_coef, wave_fit_x[p])
	Note/K wave_fit, "VP_source=" + GetWavesDataFolder(Ywave, 2) + ";VP_kind=FitEF_BE_AB;VP_output=fit_curve;"

	string fitTrace = VP_TraceOfWave("", wave_fit)
	if(strlen(fitTrace) == 0)
		AppendToGraph wave_fit vs wave_fit_x
		fitTrace = VP_TraceOfWave("", wave_fit)
		if(strlen(fitTrace))
			ModifyGraph rgb($fitTrace)=(1, 16019, 65535)
		endif
	endif

	variable EFpos = wave_coef[3]
	variable sigma = abs(wave_coef[4])
	variable fwhm  = 2.35482 * sigma

	Print "===== EF fit result, cursor A-B, BE axis ====="
	Print "EF position = ", EFpos, " eV"
	Print "Gaussian sigma = ", sigma, " eV"
	Print "Gaussian FWHM = ", fwhm, " eV"
	Print "Expected EF position on BE axis: 0 eV"

	return 1
End

Function ButtonProc_FitEF_KE_AB(string ctrlName) : ButtonControl

	WAVE/Z Ywave = CsrWaveRef(A)
	if(!WaveExists(Ywave))
		Abort "Cursor A must be placed on the target wave."
	endif

	string baseName = NameOfWave(Ywave)
	FitEF_KE_AB(VP_SuffixedName(baseName, "_EF_fit_KE"), "coef_EF_KE", 1486.6)
End

Function ButtonProc_FitEF_BE_AB(string ctrlName) : ButtonControl

	WAVE/Z Ywave = CsrWaveRef(A)
	if(!WaveExists(Ywave))
		Abort "Cursor A must be placed on the target wave."
	endif

	string baseName = NameOfWave(Ywave)
	FitEF_BE_AB(VP_SuffixedName(baseName, "_EF_fit_BE"), "coef_EF_BE")
End

// v8.3.9 safety helpers. One experiment remains one shared analysis.
Function VP_InitAnalysis()

	NewDataFolder/O root:Macro_VP
	NewDataFolder/O root:Macro_VP:UPS_analysis
	// Detect legacy state before creating defaults; never reset an existing experiment.
	NVAR/Z   oldVBM = root:Macro_VP:VBM_UPS
	NVAR/Z   oldCut = root:Macro_VP:Ecutoff_UPS
	variable legacy = NVAR_Exists(oldVBM) && NVAR_Exists(oldCut)
	string   names  = "plotn;type_bandpass_filter;Evac_LEET_der;No_of_LEIPS_wave;EF_minus_EVBM_UPSLEIPS;IP_UPS;EA_LEIPS;VBM_UPS;Ecutoff_UPS;IP_UPSLEIPS;EA_UPSLEIPS;Eg_REELS"
	variable i
	for(i = 0; i < ItemsInList(names); i += 1)
		NVAR/Z value = $("root:Macro_VP:" + StringFromList(i, names))
		if(!NVAR_Exists(value))
			variable/G $("root:Macro_VP:" + StringFromList(i, names)) = 0
		endif
	endfor
	NVAR bandpass = root:Macro_VP:type_bandpass_filter
	NVAR order    = root:Macro_VP:No_of_LEIPS_wave
	if(!legacy)
		bandpass = 1
		order    = 2
		variable/G root:Macro_VP:VP_state_version = 1
		variable/G root:Macro_VP:VP_VBM_valid     = 0
		variable/G root:Macro_VP:VP_Ecut_valid    = 0
	endif
	SVAR/Z xl     = root:Macro_VP:Xlist
	SVAR/Z yl     = root:Macro_VP:Ylist
	SVAR/Z sample = root:Macro_VP:UPS_analysis:sample_name
	if(!SVAR_Exists(xl))
		string/G root:Macro_VP:Xlist = ""
	endif
	if(!SVAR_Exists(yl))
		string/G root:Macro_VP:Ylist = ""
	endif
	if(!SVAR_Exists(sample))
		string/G root:Macro_VP:UPS_analysis:sample_name = "Li\B10\MGeP\B2\MS\B12\M"
	endif
	if(!WaveExists(root:Macro_VP:W_coef_Epeak_LEET_der))
		Make/D/N=4 root:Macro_VP:W_coef_Epeak_LEET_der = NaN
	endif
	// Biased cut-off workflow: an unset bias or extrapolation is NaN, never 0.
	NVAR/Z biasV = root:Macro_VP:UPS_bias_V
	if(!NVAR_Exists(biasV))
		variable/G root:Macro_VP:UPS_bias_V = NaN
	endif
	NVAR/Z ip0 = root:Macro_VP:IP0_UPS
	if(!NVAR_Exists(ip0))
		VP_InvalidateIP0()
	endif
	// The 0 V VBM for UPS-LEIPS is separate from the VBM of each biased spectrum.
	NVAR/Z vbm0 = root:Macro_VP:VBM_0V
	if(!NVAR_Exists(vbm0))
		variable/G root:Macro_VP:VBM_0V        = NaN
		variable/G root:Macro_VP:VP_VBM0_valid = 0
	endif
	NVAR/Z newBias = root:Macro_VP:UPS_new_bias
	if(!NVAR_Exists(newBias))
		variable/G root:Macro_VP:UPS_new_bias = NaN
	endif
	NVAR/Z live = root:Macro_VP:UPS_live_fit
	if(!NVAR_Exists(live))
		variable/G root:Macro_VP:UPS_live_fit = 0
	endif
	VP_UpdateUPSLEIPSSteps()
	string keys = "VB_graph;LEIPS_graph;REELS_graph"
	for(i = 0; i < ItemsInList(keys); i += 1)
		SVAR/Z link = $("root:Macro_VP:" + StringFromList(i, keys))
		if(!SVAR_Exists(link))
			string/G $("root:Macro_VP:" + StringFromList(i, keys)) = ""
		endif
	endfor
	VP_InitBiasTable()
	// Creates the selected-bias globals the panel controls are bound to.
	VP_RefreshBiasDisplay()
	VP_InitUPSLEIPSGlobals()
End

Function VP_IPReady()

	NVAR/Z state  = root:Macro_VP:VP_state_version
	NVAR/Z vbm    = root:Macro_VP:VBM_UPS
	NVAR/Z cutoff = root:Macro_VP:Ecutoff_UPS
	if(!NVAR_Exists(vbm) || !NVAR_Exists(cutoff))
		return 0
	endif
	if(numtype(vbm) || numtype(cutoff))
		return 0
	endif
	if(!NVAR_Exists(state))
		return 1 // legacy shared globals are deliberately accepted
	endif
	NVAR/Z vbmValid = root:Macro_VP:VP_VBM_valid
	NVAR/Z cutValid = root:Macro_VP:VP_Ecut_valid
	if(!NVAR_Exists(vbmValid) || !NVAR_Exists(cutValid))
		return 0
	endif
	return vbmValid == 1 && cutValid == 1
End

Function VP_RecordResult(WAVE source, variable kind)

	// A first recomputation in a legacy experiment retains the other existing result.
	NVAR/Z state = root:Macro_VP:VP_state_version
	if(!NVAR_Exists(state))
		variable/G root:Macro_VP:VP_state_version = 1
		variable/G root:Macro_VP:VP_VBM_valid     = 1
		variable/G root:Macro_VP:VP_Ecut_valid    = 1
	endif
	if(kind == 1)
		variable/G root:Macro_VP:VP_VBM_valid  = 1
		string/G   root:Macro_VP:VP_VBM_source = GetWavesDataFolder(source, 2)
	else
		variable/G root:Macro_VP:VP_Ecut_valid  = 1
		string/G   root:Macro_VP:VP_Ecut_source = GetWavesDataFolder(source, 2)
	endif
End

Function VP_InitTables()

	NewDataFolder/O root:Macro_VP
	NewDataFolder/O root:Macro_VP:UPS_analysis
	if(!WaveExists(root:Macro_VP:UPS_analysis:Voltage_UPS_wave))
		Make/D/N=4 root:Macro_VP:UPS_analysis:Voltage_UPS_wave = {-10, -7, -5, 0}
	endif
	if(!WaveExists(root:Macro_VP:UPS_analysis:Voltage_for_IP_UPS_wave))
		Make/D/N=3 root:Macro_VP:UPS_analysis:Voltage_for_IP_UPS_wave = {-10, -7, -5}
	endif
	string names = "EVBM_UPS_wave;Ecutoff_UPS_wave;IP_UPS_wave"
	variable i, n
	for(i = 0; i < 3; i += 1)
		string path = "root:Macro_VP:UPS_analysis:" + StringFromList(i, names)
		if(!WaveExists($path))
			n = SelectNumber(i == 0, 3, 4)
			Make/D/N=(n) $path = NaN
		endif
	endfor
End

// Parse all regions before the caller creates any published numeric waves.
// Five nonempty header rows; row 3 contains the original region name.
Function VP_ParseBlocks(WAVE/T rows, WAVE outX, WAVE outY, WAVE/T regions, WAVE starts, WAVE counts)

	Redimension/N=0 outX, outY, regions, starts, counts
	variable i = 0
	variable first
	variable last
	variable n
	variable j
	variable x
	variable y
	variable offset = 0
	variable block  = 0
	variable matched
	string   line
	for(; i < numpnts(rows);)
		if(strlen(TrimString(rows[i])) == 0)
			i += 1
			continue
		endif
		first = i
		for(; i < numpnts(rows); i += 1)
			if(strlen(TrimString(rows[i])) == 0)
				break
			endif
		endfor
		last = i
		n    = last - first - 5
		if(n < 2 || strlen(TrimString(rows[first + 2])) == 0)
			return -1
		endif
		// MultiPak's fourth header can be a pair of numeric acquisition metadata.
		// Other header rows, especially the fifth, must not consume measurements.
		for(j = first; j < (first + 5); j += 1)
			if(j == (first + 3))
				continue
			endif
			line = TrimString(rows[j])
			if(ItemsInList(line, ",") != 2)
				continue
			endif
			if(VP_NumberField(StringFromList(0, line, ",")) && VP_NumberField(StringFromList(1, line, ",")))
				x = NaN; y = NaN
				sscanf line, "%f , %f", x, y
				if(V_flag == 2 && numtype(x) == 0 && numtype(y) == 0)
					return -1
				endif
			endif
		endfor
		Redimension/N=(offset + n) outX, outY
		for(j = 0; j < n; j += 1)
			line = TrimString(rows[first + 5 + j])
			if(ItemsInList(line, ",") != 2)
				return -1
			endif
			// sscanf must consume both finite numbers. Strict numeric fields reject trailing garbage.
			if(!VP_NumberField(StringFromList(0, line, ",")) || !VP_NumberField(StringFromList(1, line, ",")))
				return -1
			endif
			x = NaN; y = NaN
			sscanf line, "%f , %f", x, y
			matched = V_flag
			if(matched != 2 || numtype(x) || numtype(y))
				return -1
			endif
			outX[offset + j] = x
			outY[offset + j] = y
		endfor
		Redimension/N=(block + 1) regions, starts, counts
		regions[block] = rows[first + 2]
		starts[block]  = offset
		counts[block]  = n
		offset        += n
		block         += 1
	endfor
	return SelectNumber(block > 0, -1, 0)
End

Function VP_NumberField(string field)

	field = TrimString(field)
	return GrepString(field, "^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)([eE][+-]?[0-9]+)?$")
End

Function VP_ImportBlocks(WAVE/T rows, string prefix, variable derivative, variable showGraphs)

	Make/FREE/D/N=0 xx, yy, starts, counts
	Make/FREE/T/N=0 regions
	if(VP_ParseBlocks(rows, xx, yy, regions, starts, counts) < 0)
		return -1
	endif
	SVAR/Z xl = root:Macro_VP:Xlist
	SVAR/Z yl = root:Macro_VP:Ylist
	variable i, n, first
	string element, xname, yname
	STRUCT Rect position
	for(i = 0; i < numpnts(regions); i += 1)
		element = regions[i]
		if(derivative == 1)
			element += "_der"
		endif
		xname = VP_UniqueWaveName(prefix + "_" + element + "_BE")
		Make/D/N=(counts[i]) $xname
		WAVE xwave = $xname
		yname = VP_UniqueWaveName(prefix + "_" + element + "_CPS")
		Make/D/N=(counts[i]) $yname
		WAVE ywave = $yname
		first = starts[i]
		xwave = xx[first + p]
		ywave = yy[first + p]
		if(SVAR_Exists(xl) && SVAR_Exists(yl))
			xl = AddListItem(GetWavesDataFolder(xwave, 2), xl, ";", Inf)
			yl = AddListItem(GetWavesDataFolder(ywave, 2), yl, ";", Inf)
		endif
		if(showGraphs)
			calc_graph_position(position)
			Display/W=(position.left, position.top, position.right, position.bottom) ywave vs xwave
			if(derivative < 0)
				graphstyle_VP()
			else
				graph_style_LEET_VP()
			endif
			TextBox/C/N=text0/F=0/A=LC/X=3/Y=40 "\\f01" + element
		endif
	endfor
	if(showGraphs)
		VP_UpdateLiveHooks()
	endif
	return 0
End

// The returned paths, not reconstructed header labels, are the import's X/Y mapping.
Function VP_ValidateCasa(WAVE/T rows, variable &first, variable &cols)

	variable i
	variable j
	variable n = numpnts(rows) - 8
	string header, field
	first = -1
	if(n < 2)
		return -1
	endif
	header = rows[7]
	cols   = ItemsInList(header, ",")
	for(i = 0; i < cols; i += 1)
		field = ReplaceString("\"", TrimString(StringFromList(i, header, ",")), "")
		field = ReplaceString(" ", field, "")
		if(cmpstr(field, "B.E.") == 0)
			first = i
			break
		endif
	endfor
	if(first < 0 || first >= (cols - 1))
		return -1
	endif
	// Complete numeric validation happens before any published wave creation.
	for(j = 8; j < numpnts(rows); j += 1)
		if(ItemsInList(rows[j], ",") != cols)
			return -1
		endif
		for(i = first; i < cols; i += 1)
			field = StringFromList(i, rows[j], ",")
			if(!VP_NumberField(field) || numtype(str2num(field)))
				return -1
			endif
		endfor
	endfor
	return 0
End

Function VP_ImportCasa(WAVE/T rows, string prefix, string &names)

	variable i
	variable first
	variable cols
	variable n      = numpnts(rows) - 8
	string   header = ""
	string field
	string base
	string path
	names = ""
	if(VP_ValidateCasa(rows, first, cols) < 0)
		return -1
	endif
	header = rows[7]
	for(i = first; i < cols; i += 1)
		field = ReplaceString("\"", StringFromList(i, header, ","), "")
		field = ReplaceString(" ", field, "")
		field = ReplaceString(".", field, "")
		base  = CleanupName(prefix + "_" + field, 0)
		path  = VP_UniqueWaveName(base)
		Make/D/N=(n) $path
		WAVE output = $path
		output = str2num(StringFromList(i, rows[p + 8], ","))
		names  = AddListItem(GetWavesDataFolder(output, 2), names, ";", Inf)
	endfor
	return 0
End

Function VP_ClampPoint(variable index, variable n)

	return max(0, min(n - 1, round(index)))
End

Function VP_PeakIndex(WAVE ywave)

	variable i
	variable best  = -1
	variable value = -Inf
	for(i = 0; i < numpnts(ywave); i += 1)
		if(numtype(ywave[i]) == 0 && ywave[i] > value)
			best  = i
			value = ywave[i]
		endif
	endfor
	return best
End

Function VP_ValidateCursors(string first, string second, variable minimum, variable &p1, variable &p2)

	WAVE/Z ya = CsrWaveRef($first)
	WAVE/Z yb = CsrWaveRef($second)
	WAVE/Z xa = CsrXWaveRef($first)
	WAVE/Z xb = CsrXWaveRef($second)
	if(!WaveExists(ya) || !WaveExists(yb))
		return -1
	endif
	if(!WaveRefsEqual(ya, yb) || cmpstr(CsrInfo($first), "") == 0 || cmpstr(CsrInfo($second), "") == 0)
		return -1
	endif
	if(WaveExists(xa) != WaveExists(xb))
		return -1
	endif
	if(WaveExists(xa))
		if(!WaveRefsEqual(xa, xb))
			return -1
		endif
	endif
	// Identical Y waves may occur as multiple traces; require identical trace too.
	if(cmpstr(StringByKey("TNAME", CsrInfo($first)), StringByKey("TNAME", CsrInfo($second))) != 0)
		return -1
	endif
	if(NumberByKey("ISFREE", CsrInfo($first)) || NumberByKey("ISFREE", CsrInfo($second)))
		return -1
	endif
	p1 = min(pcsr($first), pcsr($second))
	p2 = max(pcsr($first), pcsr($second))
	if(p1 < 0 || p2 >= numpnts(ya) || (p2 - p1 + 1) < minimum)
		return -1
	endif
	variable i
	variable x
	variable xmin = Inf
	variable xmax = -Inf
	for(i = p1; i <= p2; i += 1)
		x = pnt2x(ya, i)
		if(WaveExists(xa))
			if(i >= numpnts(xa))
				return -1
			endif
			x = xa[i]
		endif
		if(numtype(ya[i]) || numtype(x))
			return -1
		endif
		xmin = min(xmin, x)
		xmax = max(xmax, x)
	endfor
	if(minimum > 1 && xmax <= xmin)
		return -1
	endif
	return 0
End

Function VP_StoreLine(WAVE source, WAVE coefficients, variable kind, [WAVE/Z sourceX])

	DFREF  folder = GetWavesDataFolderDFR(source)
	string suffix = SelectString(kind == 3 || kind == 4, "VBM", "Ecut")
	string role   = SelectString(kind == 1 || kind == 3, "BG", "edge")
	string name   = "coef_" + role + "_" + suffix
	Duplicate/O coefficients, folder:$name
	WAVE   stored = folder:$name
	string xpath  = "scaled:" + num2str(DimOffset(source, 0)) + ":" + num2str(DimDelta(source, 0))
	if(!ParamIsDefault(sourceX) && WaveExists(sourceX))
		xpath = GetWavesDataFolder(sourceX, 2)
	endif
	Note/K stored, "VP_source=" + GetWavesDataFolder(source, 2) + ";VP_kind=" + num2str(kind) + ";VP_xsource=" + xpath + ";"
	// Compatibility aliases are the last successful result, never calculation fallback.
	Duplicate/O stored, folder:$("coef_" + role)
End

Function VP_CoefMatches(WAVE/Z coefficients, WAVE/Z source, variable kind)

	if(!WaveExists(coefficients) || !WaveExists(source))
		return 0
	endif
	if(numpnts(coefficients) != 2)
		return 0
	endif
	variable actualKind = NumberByKey("VP_kind", note(coefficients), "=", ";")
	// A constant REELS background is a VBM background, but retains its original kind.
	return cmpstr(StringByKey("VP_source", note(coefficients), "=", ";"), GetWavesDataFolder(source, 2)) == 0 && (actualKind == kind || (kind == 2 && actualKind == 5))
End

Function/WAVE VP_ResultSource(variable kind)

	string   first        = SelectString(kind == 2, "A", "E")
	string   second       = SelectString(kind == 2, "C", "G")
	variable edgeKind     = SelectNumber(kind == 2, 1, 3)
	variable bgKind       = SelectNumber(kind == 2, 2, 4)
	WAVE/Z   cursorSource = CsrWaveRef($first)
	if(!WaveExists(cursorSource))
		WAVE/Z cursorSource = CsrWaveRef($second)
	endif
	if(WaveExists(cursorSource))
		return cursorSource
	endif
	// Without a cursor accept only one unambiguous source with matching fit provenance.
	string traces   = TraceNameList("", ";", 1)
	string suffix   = SelectString(kind == 2, "VBM", "Ecut")
	WAVE/Z selected = $""
	variable i
	for(i = 0; i < ItemsInList(traces); i += 1)
		WAVE/Z candidate = TraceNameToWaveRef("", StringFromList(i, traces))
		if(!WaveExists(candidate) || strlen(StringByKey("VP_source", note(candidate), "=", ";")))
			continue
		endif
		DFREF  folder = GetWavesDataFolderDFR(candidate)
		WAVE/Z edge   = folder:$("coef_edge_" + suffix)
		WAVE/Z bg     = folder:$("coef_BG_" + suffix)
		if(VP_CoefMatches(edge, candidate, edgeKind) && VP_CoefMatches(bg, candidate, bgKind))
			if(WaveExists(selected) && !WaveRefsEqual(selected, candidate))
				return $""
			endif
			WAVE selected = candidate
		endif
	endfor
	return selected
End

Function VP_Intersection(WAVE/Z edge, WAVE/Z bg)

	if(!WaveExists(edge) || !WaveExists(bg))
		return NaN
	endif
	if(numpnts(edge) != 2 || numpnts(bg) != 2)
		return NaN
	endif
	if(numtype(edge[0]) || numtype(edge[1]) || numtype(bg[0]) || numtype(bg[1]))
		return NaN
	endif
	variable denominator = bg[1] - edge[1]
	if(abs(denominator) <= (1e-12 * max(1, max(abs(bg[1]), abs(edge[1])))))
		return NaN
	endif
	variable result = (edge[0] - bg[0]) / denominator
	if(numtype(result))
		return NaN
	endif
	return result
End

Function VP_FinitePairs(WAVE sourceY, WAVE sourceX, WAVE outY, WAVE outX)

	variable i
	variable n = 0
	Redimension/N=0 outY, outX
	for(i = 0; i < min(numpnts(sourceY), numpnts(sourceX)); i += 1)
		if(numtype(sourceY[i]) || numtype(sourceX[i]))
			continue
		endif
		Redimension/N=(n + 1) outY, outX
		outY[n] = sourceY[i]
		outX[n] = sourceX[i]
		n      += 1
	endfor
	return n
End

Function VP_PlaceCursor(string cursorName, variable traceIndex, variable index)

	string trace  = StringFromList(traceIndex, TraceNameList("", ";", 5))
	WAVE/Z source = TraceNameToWaveRef("", trace)
	if(!WaveExists(source) || numpnts(source) < 1)
		return -1
	endif
	Cursor/P $cursorName, $trace, VP_ClampPoint(index, numpnts(source))
	return 0
End

Function/S VP_UniqueWaveName(string base)

	base = CleanupName(base, 0)
	if(CheckName(base, 1) == 0)
		return base
	endif
	return UniqueName(base, 1, 0)
End

Function VP_ValidateCasaRegions(WAVE/T rows, WAVE bounds)

	variable region, first, cols
	if(numpnts(bounds) < 2)
		return -1
	endif
	for(region = 0; region < (numpnts(bounds) - 1); region += 1)
		if(numtype(bounds[region]) || numtype(bounds[region + 1]))
			return -1
		endif
		if(bounds[region] < 0 || bounds[region + 1] > numpnts(rows) || (bounds[region + 1] - bounds[region]) < 10)
			return -1
		endif
		Duplicate/FREE/RMD=[bounds[region], bounds[region + 1] - 1] rows, block
		if(VP_ValidateCasa(block, first, cols) < 0)
			return -1
		endif
	endfor
	return 0
End

// Appends suffix while keeping the result within Igor 8's 255-byte name limit.
Function/S VP_SuffixedName(string base, string suffix)

	string   cleaned = CleanupName(base, 0)
	variable limit   = max(1, 255 - strlen(suffix))
	if(strlen(cleaned) > limit)
		cleaned = cleaned[0, limit - 1]
	endif
	return cleaned + suffix
End

// Reserve the fit suffix and numeric uniqueness suffix within Igor8's 255-byte limit.
// Only a matching fit output may be reused; a measured source is never a destination.
// Reuses the fit curve of this source and kind, also among base0, base1, ...;
// otherwise returns the first free name, so repeated fits never pile up curves.
Function/S VP_FitCurveName(WAVE source, string suffix, variable kind)

	DFREF previous = GetDataFolderDFR()
	DFREF folder   = GetWavesDataFolderDFR(source)
	SetDataFolder folder
	string   base        = CleanupName(NameOfWave(source), 0)
	variable prefixBytes = max(1, 240 - strlen(suffix))
	base = base[0, min(strlen(base), prefixBytes) - 1] + suffix
	string existing = WaveList(base + "*", ";", "")
	string name     = ""
	variable i
	for(i = 0; i < ItemsInList(existing); i += 1)
		name = StringFromList(i, existing)
		WAVE/Z candidate = $name
		if(WaveExists(candidate) && VP_IsFitCurveOf(candidate, source, kind))
			SetDataFolder previous
			return name
		endif
	endfor
	string freeName = ""
	for(i = -1; i < 10000; i += 1)
		name = SelectString(i < 0, base + num2str(i), base)
		WAVE/Z candidate = $name
		if(!WaveExists(candidate))
			if(CheckName(name, 1) == 0)
				freeName = name
				break
			endif
			continue
		endif
		if(VP_IsFitCurveOf(candidate, source, kind))
			SetDataFolder previous
			return name
		endif
	endfor
	if(strlen(freeName) == 0)
		freeName = UniqueName(base, 1, 0)
	endif
	SetDataFolder previous
	return freeName
End

Function VP_IsFitCurveOf(WAVE candidate, WAVE source, variable kind)

	if(WaveRefsEqual(candidate, source))
		return 0
	endif
	string provenance = note(candidate)
	string sourcePath = StringByKey("VP_source", provenance, "=", ";")
	WAVE/Z recorded   = $sourcePath
	if(!WaveExists(recorded))
		return 0
	endif
	return WaveRefsEqual(recorded, source) && cmpstr(sourcePath, GetWavesDataFolder(source, 2)) == 0 && cmpstr(StringByKey("VP_output", provenance, "=", ";"), "fit_curve") == 0 && NumberByKey("VP_curve_kind", provenance, "=", ";") == kind
End
