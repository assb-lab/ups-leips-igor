#pragma TextEncoding = "UTF-8"
#pragma rtGlobals=3		// Use modern global access method and strict wave access.

// Macro versa Probe v8.3.9
// Requirements: IgorPro64 v8.0

Menu  "Macros"
	submenu "Macro_VersaProbe_v8_3_9"
		"XPSload_VP,load XPS data (csv) outputted by Multipak ",XPSload_VP()
		"XPSsave_VP(),Save txt data for CasaXPS",XPSsave_VP()
		"Casaload_All(),load XPS data (csv) outputted by CasaXPS ", Casaload_All()
		"UPS_analysis", UPS_analysis_new()
		"Copytraces2(), Copytraces: 2nd active to active graph/SV",Copytraces2()
		"Copytraces_oft(), Copytraces_with_ofset",Copytraces_oft()
		"intitCP_VP(),Initialize_ofset: ofsetvalue,increment(recommend=1),",intitCP_VP(oftCP1,intCP1)
		"Fit EF from cursor A and B",ButtonProc_FitEF_BE_AB("")
		
	end
end

macro UPS_analysis_new()
	VP_InitAnalysis()
	UPS_analysis()
	SetDataFolder root:
end

macro ec()
	String ab=GetScrapText()
	DoAlert 1, "Execute this clipboard text as Igor commands?\r\r"+ab
	if (V_flag==1)
		Execute/P ab
	endif
end

macro XPSload_VP()
	Newdatafolder/O/S root:Macro_VP
	variable/G plotn
	string/G Xlist
	string/G Ylist
	
	do
		XPSload1_VP()
	while(1)
End

function XPSload1_VP()
	
	SVAR xl = root:Macro_VP:Xlist
	SVAR yl = root:Macro_VP:Ylist
	
	SetDataFolder root:
	String Filename=""
	String Filepath=""
	String columnInfoStr =""
	
	Variable a 
	String fileFilters = "csv file :.csv;"
	OPEN/D/R/F=fileFilters/Z=2 a
	Filename = S_fileName
	Filepath = S_fileName
     	 
	if(cmpstr(Filename,"")==0) 
		abort
	Endif
  	
	format_filename_VP(Filename)
	columnInfoStr +="N="+Filename+";"
	
	DFREF staging=NewFreeDataFolder()
	SetDataFolder staging
	LoadWave/A/Q/J/K=2/V={"","\t,",0,0}/B=columnInfoStr Filepath
	print "output "+Filename
	 
	Wave/T Fname=$(Filename)
	Make/FREE/D/N=0 checkX,checkY,checkStarts,checkCounts
	Make/FREE/T/N=0 checkRegions
	if (VP_ParseBlocks(Fname,checkX,checkY,checkRegions,checkStarts,checkCounts)<0)
		SetDataFolder root:
		Abort "Invalid spectrum CSV. No spectra were imported."
	endif
	SetDataFolder root:
	NewDataFolder/O/S $Filename
	Variable status=VP_ImportBlocks(Fname,Filename,-1,1)
	KillWaves Fname
	if (status<0)
		Abort "Invalid spectrum CSV: expected five header rows and at least two finite X,Y points per region. No spectra were imported."
	endif
End

function graphstyle_VP()

	ModifyGraph margin(left)=60,margin(bottom)=43,expand=-1,gfSize=12,width=226.772
	ModifyGraph height=170.079
	ModifyGraph lSize=1.5
	ModifyGraph tick=2
			
	if(strlen(AxisInfo("","right")) ==0)
		ModifyGraph mirror=1
	else
		ModifyGraph mirror(bottom)=1
	endif
	ModifyGraph nticks(left)=4,nticks(bottom)=10
	ModifyGraph font="Arial"
	ModifyGraph minor=1
	ModifyGraph sep(left)=10
	ModifyGraph fSize=14
	ModifyGraph noLabel=0
	Label left "\\Z16\\f01\r Intensity / a.u. "
	Label bottom "\\Z16\\f01Binding Energy / eV"
	SetAxis/A/R bottom
End


macro XPSsave_VP()

	setdatafolder root:
	XPSsave1_VP()
end

function XPSsave1_VP()
	SVAR/Z xl=root:Macro_VP:Xlist
	SVAR/Z yl=root:Macro_VP:Ylist
	int i=0,imax =itemsinlist(xl)
	string output,filename

	NewPath/O/M="input save path name" pathname1
	if (V_Flag)
		print "You chose to cancel."
		return -1
	Endif

	print "The number of item is "+num2str(imax)

	for(i=0;i<imax;i++)
		print StringFromList(i,xl)
		output = StringFromList(i,xl)+";"+StringFromList(i,yl)
		filename = ParseFilePath(0, StringFromList(i,yl), ":", 1,0)+".txt"
		Save/O/J/B/M="\r\n"/P=pathname1 output as filename
	Endfor
end

macro Casaload()
	Newdatafolder/O/S root:Macro_VP
	Make/O/N=(13,3) root:Macro_VP:ColorforXPS={{0,48059,35980,19018,32896,32896,65535,65535,54414,32767,51632,64342,52428},{0,17733,44461,32125,25700,32896,32896,40349,65535,65535,46669,33959,52425},{0,16962,18247,48059,41634,0,49344,28527,32767,59884,65535,65535,1}}
	variable/G plotcas

	do
		Casaload1()
	while(1)
End


function Casaload1()	
	setdataFolder root:
	variable a
	string Filepath 
	string Filename=""
	String fileFilters = "csv file :.csv;"
	string columnInfoStr=""
	OPEN/D/R/F=fileFilters/Z=2 a

	Filename = S_fileName
	Filepath = S_fileName
     	
	Filename = ParseFilePath(0, Filename , ":",  1, 0 )
	Filename = ParseFilePath(0, Filename , ".",  0, 0 )
   
	
	if(cmpstr(Filename,"")==0) 
		abort
	Endif
	if (GrepString(Filename[0],"[0-9]"))
		Filename ="a"+Filename
	Endif
	columnInfoStr +="N="+Filename+";"
	
	DFREF staging=NewFreeDataFolder()
	SetDataFolder staging
	LoadWave/A/Q/J/K=2/V={"","\t,",0,0}/B=columnInfoStr Filepath
	
	
	WAVE/T dataw=$(Filename)
	SetDataFolder root:
	NewDataFolder/O/S $Filename
	String importedNames=""
	if (VP_ImportCasa(dataw,Filename,importedNames)<0)
		Abort "Invalid CasaXPS CSV: missing B.E. header or invalid numeric columns. No numeric waves were imported."
	endif
	Variable wavst=0, wavlst=ItemsInList(importedNames), i
	String wavname=""
	Struct Rect graph_pos		
	calc_graph_position(graph_pos)	

	string wavnam0
	Display /W=(graph_pos.left,graph_pos.top,graph_pos.right,graph_pos.bottom)
	
	for(i=wavst+1;i<wavlst;i++)
		wavname=StringFromList(i,importedNames)
		wavnam0=StringFromList(0,importedNames)
		appendtograph $(wavname) vs $(wavnam0)
		
	endfor
	

	graphstyle_VP()

	Textbox/C/N=text0/F=0/A=LC/X=5/Y=40.00 "\f01"+Filename
	waveclear dataw
	
end
	
	
function xpscolorset(i,j)
	variable i,j
	j=mod(i,12)
	
	WAVE Clrwav=	root:Macro_VP:ColorforXPS
	ModifyGraph/Z rgb[i]=(Clrwav[j][0],Clrwav[j][1],Clrwav[j][2])
	waveclear	 Clrwav
end


macro Casaload_All() 
	//Load the csv data outputted by "save tab ASCII" in CasaXPS.
	// please select "Columns of Tables" 
	
	print "Start CasaLoad_All()"
	
	Newdatafolder/O/S root:Macro_VP
	variable/G root:Macro_VP:plotn
	Make/O/N=(13,3) root:Macro_VP:ColorforXPS={{0,48059,35980,19018,32896,32896,65535,65535,54414,32767,51632,64342,52428},{0,17733,44461,32125,25700,32896,32896,40349,65535,65535,46669,33959,52425},{0,16962,18247,48059,41634,0,49344,28527,32767,59884,65535,65535,1}}
	variable/G plotcas
	do
		Casaload_All1()
	while(1)
End

function Casaload_All1()

	setdatafolder root:
	
	variable a
	string Filepath 
	string Filename=""
	String fileFilters = "csv file :.csv;"
	string columnInfoStr=""
	OPEN/D/R/F=fileFilters/Z=2 a


	Filename = S_fileName
	Filepath = S_fileName
     	
	Filename = ParseFilePath(0, Filename , ":",  1, 0 )
	Filename = ParseFilePath(0, Filename , ".",  0, 0 )
   
	
	if(cmpstr(Filename,"")==0) 
		abort
	Endif
	if (GrepString(Filename[0],"[0-9]"))
		Filename ="a"+Filename
	Endif
	DFREF staging=NewFreeDataFolder()
	SetDataFolder staging
	String rawName="VP_CasaRaw"
	columnInfoStr +="N="+rawName+";"
	
	LoadWave/A/Q/J/K=2/V={"","\t,",0,0}/B=columnInfoStr Filepath
	
	wave/T wl=$rawName
	
	print "load file is "+Filepath
	
	grep/Q/E="Characteristic"/INDX wl 
	wave tes=W_index
	
	tes -=1
	
	variable elenum=numpnts(tes)
	if (elenum<1)
		SetDataFolder root:
		Abort "Invalid CasaXPS CSV: no Characteristic region headers found."
	endif
	print "The number of region is "+num2str(elenum)
	insertpoints elenum, 1, tes
	tes[elenum]=numpnts(wl)
	
	
	if (VP_ValidateCasaRegions(wl,tes)<0)
		SetDataFolder root:
		Abort "Invalid CasaXPS region: expected a B.E. header and at least two finite numeric rows. No numeric waves were imported."
	endif
	variable i,j,imax
	
	imax= numpnts(tes)
	string xl="",xbuf=""
	for(i=0;i<imax-1;i++)
		j=tes[i]+2
		wl[j] =replacestring(" ",wl[j],"")
		wl[j] =replacestring("\"",wl[j],"")
		wl[j] =replacestring(".",wl[j],"")
		wl[j] =replacestring("/2",wl[j],"")
		
		xbuf=StringFromList(2,wl[j],",")
		if(cmpstr(xbuf,"")==0)
			xl=removelistitem(i+1,AddListItem("reg"+num2str(i+1),xl,";",i),";")
		else 
			xl=AddListItem(xbuf,xl,";",ItemsInList(xl))
		endif
	endfor
	
	Prompt xl, "Enter region name:"
	DoPrompt "Enter region name", xl
	if (V_flag)
		SetDataFolder root:
		return -1
	endif
	print "The names of regions are as follows: "
	print xl
	
	string wavbuf=""
	NewDataFolder/O $("root:"+Filename)
	for(i=0;i<elenum;i++)
		
		SetDataFolder staging
		wavbuf=(Filename)+"_"+num2str(i+1)+"_"+StringFromList(i,xl,";")
		wavbuf=VP_UniqueWaveName(wavbuf)
		Duplicate/RMD=[tes[i], tes[i+1]-1] wl, $(wavbuf)
		Casaload_All2(wavbuf,Filename)
		SetDataFolder staging
		killwaves $(wavbuf)
	endfor
	killwaves $rawName,tes
	SetDataFolder root:
	waveclear wl,tes
	
end

function Casaload_All2(wavnam,fn)
	string wavnam
	string fn	

	WAVE/T dataw=$(wavnam)
	setdataFolder root:
	NewdataFolder/O/S $("root:"+fn+":'"+wavnam+"'")	
		
	String importedNames=""
	if (VP_ImportCasa(dataw,wavnam,importedNames)<0)
		Abort "Invalid CasaXPS CSV: missing B.E. header or invalid numeric columns. No numeric waves were imported."
	endif
	Variable wavst=0, wavlst=ItemsInList(importedNames), i
	String wavname=""
	Struct Rect graph_pos		
	calc_graph_position(graph_pos)
			
	string wavnam0
	Display /W=(graph_pos.left,graph_pos.top,graph_pos.right,graph_pos.bottom)
	
	WAVE Clrwav=	root:Macro_VP:ColorforXPS
	variable l=0
	
	for(i=wavst+1;i<wavlst;i++)
		wavname=StringFromList(i,importedNames)
		wavnam0=StringFromList(0,importedNames)
		appendtograph $(wavname) vs $(wavnam0)
		l=mod((i-wavst-1),13)
		ModifyGraph rgb[i-wavst-1]=(Clrwav[l][0],Clrwav[l][1],Clrwav[l][2]),mode[i-wavst-1]=7,hbFill[i-wavst-1]=2,toMode[i-wavst-1]=1
		
	endfor	

	graphstyle_VP()
	
	ModifyGraph mode[0]=3,marker[0]=8,opaque[0]=1,msize[0]=2,rgb[0]=(0,0,0),mrkThick[0]=0.5
	if (wavlst-wavst>=3)
		ModifyGraph rgb[wavlst-2-wavst-1]=(34952,34952,34952), mode[wavlst-2-wavst-1]=0
	endif
	ModifyGraph rgb[wavlst-1-wavst-1]=(65535,0,0),mode[wavlst-1-wavst-1]=0
	reorderTraces _front_, {$(StringFromList(0,traceNameList("",";",1+4),";"))}
	Textbox/C/N=text0/F=0/A=LC/X=5/Y=40.00 "\f01"+ParseFilePath(0, replacestring(fn,wavnam,""), "_", 1, 0)
	waveclear dataw,Clrwav

	setdatafolder root:			
end

function Copytracesold() // second active window to active window
	setdataFolder root:
	killstrings/Z fldrSav0
	string text1=WinRecreation(stringfromlist(1, winlist("*",";","win:1")),0)
	wave/T p1=ListToTextWave(text1, "\r")
	p1= replaceString("\t",p1,"")
	
	string dtb=getDataFolder(1)
	Execute p1[2]
	Execute p1[3]
	p1[4]=replaceString(ParseFilePath(0, p1[4] , " ",  0, 0 ) +" "+ParseFilePath(0, p1[4] , " ",  0, 1 )+" ",p1[4],"AppendToGraph ")
	p1[4]=replaceString(" as ", p1[4] , " //")
	Execute p1[4]
	
	grep/Q/E="Label"/INDX p1 
	wave tes=W_index
	
	variable imax=tes[0]-1
	
	int i=0
	for(i=5;i<imax;i++)
		Execute/Z p1[i]
	endfor

	setdataFolder $(dtb)
	killstrings/Z fldrSav0
	killwaves tes
	
	waveclear p1,tes
	setdatafolder root:

End

function Copytraces2() // second active window to active window
	setdataFolder root:
	killstrings/Z fldrSav0
	string text1=WinRecreation(stringfromlist(1, winlist("*",";","win:1")),0)
	wave/T p1=ListToTextWave(text1, "\r")
	p1= replaceString("\t",p1,"")
	
	string dtb=getDataFolder(1)
	
	grep/Q/E="Label"/INDX p1 
	wave tes=W_index
	
	variable imax=tes[0]-1
	
	int i=0
	for(i=2;i<imax;i++)
		if(stringmatch(p1[i],"*Display*")==1)
			p1[i]=replaceString(ParseFilePath(0, p1[i] , " ",  0, 0 ) +" "+ParseFilePath(0, p1[i] , " ",  0, 1 )+" ",p1[i],"AppendToGraph ")
			p1[i]=replaceString(" as ", p1[i] , " //")
		Endif
		
		Execute/Z p1[i]
	endfor

	setdataFolder $(dtb)
	killstrings/Z fldrSav0
	killwaves tes
	
	waveclear p1,tes
	setdatafolder root:
	
End


function offsetgraph_VP()
	NVAR oftC = root:Macro_VP:oftCP
	NVAR intC = root:Macro_VP:intCP
	
	variable i,imax
	
	string tlist=tracenameList(stringfromlist(1, winlist("*",";","win:1")),";",1+4)
	imax=itemsInList(tlist)
	
	for(i=0;i<imax;i++)
		ModifyGraph offset($(stringfromlist(i, tlist)))={0,oftC*intC}
	endfor
	intC +=1
end


function intitCP_VP(oftCP1,intCP1)
	variable oftCP1,intCP1
	Newdatafolder/O/S root:Macro_VP
	variable/G oftCP=oftCP1
	variable/G intCP=intCP1
	setdatafolder root:
end


function Copytraces_oft()
	Copytraces2()
	offsetgraph_VP()
end


function fit_UPS_base(name_savedata, name_of_coef, typ)
	String name_savedata, name_of_coef
	Variable typ
	if (typ<1 || typ>5)
		Abort "Unknown fit kind."
	endif
	String cursors=StringFromList(typ-1,"A;C;E;G;C")
	String second=StringFromList(typ-1,"B;D;F;H;C")
	Variable p1,p2
	if (VP_ValidateCursors(cursors,second,SelectNumber(typ==5,3,1),p1,p2)<0)
		Abort "Place fit cursors on the same source Y/X trace with enough finite points and distinct X values."
	endif
	Wave Ywave=CsrWaveRef($cursors)
	Wave/Z Xwave=CsrXWaveRef($cursors)
	DFREF folder=GetWavesDataFolderDFR(Ywave)
	Make/FREE/D/N=2 coefficients
	if (typ==5)
		coefficients[0]=Ywave[p1]
		coefficients[1]=0
	else
		Variable V_fitError=0
		if (WaveExists(Xwave))
			CurveFit/Q/N line,kwCWave=coefficients Ywave[p1,p2] /X=Xwave
		else
			CurveFit/Q/N line,kwCWave=coefficients Ywave[p1,p2]
		endif
		if (V_fitError || numtype(coefficients[0]) || numtype(coefficients[1]))
			Abort "Line fit failed. Existing coefficients were preserved."
		endif
	endif
	VP_StoreLine(Ywave,coefficients,typ,sourceX=Xwave)
	// Name fit curves from the cursor source, never the first graph trace.
	String suffix=SelectString(typ==3 || typ==4,"VBM","Ecut")
	String role=SelectString(typ==1 || typ==3,"BG","edge")
	name_savedata=VP_FitCurveName(Ywave,"_"+role+"_fit_"+suffix,typ)
	GetAxis/Q bottom
	Variable xmin=V_min,xmax=V_max
	GetAxis/Q left
	Variable ymin=V_min,ymax=V_max
	Variable intercept=coefficients[0],slope=coefficients[1]
	Variable lo=min(intercept+slope*xmin,intercept+slope*xmax),hi=max(intercept+slope*xmin,intercept+slope*xmax)
	if (slope!=0 && (hi>ymax || lo<ymin))
		xmin=max(xmin,min((ymin-intercept)/slope,(ymax-intercept)/slope))
		xmax=min(xmax,max((ymin-intercept)/slope,(ymax-intercept)/slope))
	endif
	if (xmax<=xmin)
		GetAxis/Q bottom
		xmin=V_min; xmax=V_max
	endif
	Make/D/O/N=2 folder:$name_savedata
	Wave fit=folder:$name_savedata
	SetScale/P x xmin,xmax-xmin,"",fit
	fit=intercept+slope*(xmin+p*(xmax-xmin))
	Note/K fit,"VP_source="+GetWavesDataFolder(Ywave,2)+";VP_kind="+suffix+";VP_output=fit_curve;VP_curve_kind="+num2str(typ)+";"
	if (WhichListItem(name_savedata,TraceNameList("",";",1))<0)
		AppendToGraph fit
		ModifyGraph rgb($name_savedata)=(1,16019,65535)
	endif
	return 0
end

Function ButtonProc_REELS_BG_VP(ctrlName) : ButtonControl
	String ctrlName
	variable keys =getkeystate(0)
	
	if(keys== 4)
		fit_UPS_base(NameOfWave(WaveRefIndexed("",0,1))+"_BG_fit_VBM","coef_BG",5)
	else
		fit_UPS_base(NameOfWave(WaveRefIndexed("",0,1))+"_BG_fit_VBM","coef_BG",2)
	endif
End


function calc_VBM_or_Ecutoff_or_EA(typ)
	variable typ
	Wave/Z source=VP_ResultSource(typ)
	if (!WaveExists(source))
		Abort "Select the source spectrum with a fit cursor and refit both lines for this calculation."
	endif
	DFREF data_folder=GetWavesDataFolderDFR(source)

	Variable keys = GetKeyState(0)
	
	String suffix=SelectString(typ==2,"VBM","Ecut")
	Wave/Z coef_BG=data_folder:$("coef_BG_"+suffix)
	Wave/Z coef_edge=data_folder:$("coef_edge_"+suffix)
	Variable edgeKind=SelectNumber(typ==2,1,3), bgKind=SelectNumber(typ==2,2,4)
	if (!VP_CoefMatches(coef_edge,source,edgeKind) || !VP_CoefMatches(coef_BG,source,bgKind))
		Abort "Refit both edge and background for this source and fit kind. Legacy generic coefficients are preserved but cannot identify their source."
	endif
	if (cmpstr(StringByKey("VP_xsource",note(coef_edge),"=",";"),StringByKey("VP_xsource",note(coef_BG),"=",";"))!=0)
		Abort "Edge and background were fitted with different X sources. Refit both lines on one trace."
	endif
	Variable x=VP_Intersection(coef_edge,coef_BG)
	if (numtype(x))
		Abort "Cannot calculate an intersection: nonfinite or parallel fitted lines."
	endif
	string label_VBM = num2str(x)+" eV"
	
		
	switch(typ)	// numeric switch
		case 1:	// execute if case matches expression
			print "EVBM= "+label_VBM
			label_VBM= "\\f02E\\f00\\BVBM\\M = "+label_VBM
			TextBox/C/N=label_VBM/F=0/A=RC/X=4.0/Y=40.00/B=1 label_VBM
		
			variable/G data_folder:$(NameOfWave(source)+"_VBM") =x
			Nvar VBM_UPS=root:Macro_VP:VBM_UPS
			VBM_UPS =x
			VP_RecordResult(source,1)
			break		// exit from switch
		case 2:
			print "Ecutoff= "+label_VBM
			label_VBM= "\\f02E\\f00\\Bcut-off\\M = "+label_VBM
			TextBox/C/N=label_Ecutoff/F=0/A=RC/X=4.0/Y=29/B=1 label_VBM
			variable/G data_folder:$(NameOfWave(source)+"_Ecutoff") =x
			Nvar Ecutoff_UPS=root:Macro_VP:Ecutoff_UPS
			Ecutoff_UPS =x
			VP_RecordResult(source,2)
		
			break
		case 3:
			print "EA= "+label_VBM
			label_VBM= "EA = "+label_VBM
			TextBox/C/N=label_EA/F=0/A=LC/X=4.00/Y=28.00/B=1 label_VBM
			variable/G data_folder:$(NameOfWave(source)+"_EA") =x
		
			Nvar EA_LEIPS=root:Macro_VP:EA_LEIPS
			EA_LEIPS =x
			Variable/G root:Macro_VP:VP_EA_valid=1
			String/G root:Macro_VP:VP_EA_source=GetWavesDataFolder(source,2)
		
			break		
		case 4: //REELS
		
			if (keys == 4)
			
			else
				x = 1000-x
			endif		
		
			label_VBM = num2str(x)+" eV"
		
			print "Eg= "+label_VBM
			label_VBM= "\\f02E\\f00\\Bg\\M = "+label_VBM
			TextBox/C/N=label_REELS/F=0/A=LC/X=4.00/Y=28.00/B=1 label_VBM
			variable/G data_folder:$(NameOfWave(source)+"_EA") =x
		
			Nvar Eg_REELS=root:Macro_VP:Eg_REELS
			Eg_REELS =x
			Variable/G root:Macro_VP:VP_Eg_valid=1
			String/G root:Macro_VP:VP_Eg_source=GetWavesDataFolder(source,2)
		
			break		
	endswitch
end

function calc_IP_VP()
	if (!VP_IPReady())
		Abort "Calculate VBM and cutoff before calculating IP."
	endif
	NVAR value_VBM = root:Macro_VP:VBM_UPS
	NVAR value_Ecutoff = root:Macro_VP:Ecutoff_UPS
	
	variable IP = 21.22-(value_Ecutoff-value_VBM)
	string label_IP = "IP = "+num2str(IP)+ " eV"
	print "IP= hν - (Ecutoff - EVBM) = 21.22 - (" +num2str(value_Ecutoff) +" - "+ num2str(value_VBM) + ") = "+num2str(IP)+" eV"
	TextBox/C/N=label_IP/F=0/A=RC/X=4.0/Y=18.5/B=1 label_IP


	string label_VBM = num2str(value_VBM)+" eV"
	print "EVBM= "+label_VBM
	label_VBM= "\\f02E\\f00\\BVBM\\M = "+label_VBM
	TextBox/C/N=label_VBM/F=0/A=RC/X=4.0/Y=40.00/B=1 label_VBM
	
	string label_Ecutoff = num2str(value_Ecutoff)+" eV"
	print "Ecutoff= "+label_Ecutoff
	label_Ecutoff= "\\f02E\\f00\\Bcut-off\\M = "+label_Ecutoff
	TextBox/C/N=label_Ecutoff/F=0/A=RC/X=4.0/Y=29/B=1 label_Ecutoff
	
	
	Nvar IP_UPS=root:Macro_VP:IP_UPS
	IP_UPS =IP
	Variable/G root:Macro_VP:VP_IP_valid=1
	
end


Function ButtonProc_VBM_VP(ctrlName) : ButtonControl
	String ctrlName
	calc_VBM_or_Ecutoff_or_EA(1)
End

Function ButtonProc_1_VP(ctrlName) : ButtonControl
	String ctrlName
	fit_UPS_base(NameOfWave(WaveRefIndexed("",0,1))+"_edge_fit_VBM","coef_edge",1)
End

Function ButtonProc_1_2_VP(ctrlName) : ButtonControl
	String ctrlName
	fit_UPS_base(NameOfWave(WaveRefIndexed("",0,1))+"_edge_fit_Ecut","coef_edge",3)
End

Function ButtonProc_2_VP(ctrlName) : ButtonControl
	String ctrlName
	fit_UPS_base(NameOfWave(WaveRefIndexed("",0,1))+"_BG_fit_VBM","coef_BG",2)
End

Function ButtonProc_2_2_VP(ctrlName) : ButtonControl
	String ctrlName
	fit_UPS_base(NameOfWave(WaveRefIndexed("",0,1))+"_BG_fit_Ecut","coef_BG",4)
End

Function ButtonProc_Ecut_VP(ctrlName) : ButtonControl
	String ctrlName
	calc_VBM_or_Ecutoff_or_EA(2)
End

Window UPS_analysis() : Panel
	PauseUpdate; Silent 1		// building window...
	NewPanel /W=(831,349,1499,858) as "UPS_analysis"
	ModifyPanel fixedSize=1
	SetDrawLayer UserBack
	SetDrawEnv fsize= 16
	DrawText 15,25,"\\f01Analyze UPS spectra "
	DrawText 21,126,"Cursor(A, B)"
	DrawText 20,189,"Cursor(C, D)"
	SetDrawEnv dash= 3
	DrawLine 7,388,225,388
	SetDrawEnv dash= 3
	DrawLine 7,78,221,78
	DrawText 147,126,"Cursor(E, F)"
	DrawText 148,189,"Cursor(G, H)"
	SetDrawEnv linethick= 2,arrow= 1,arrowfat= 0.8
	DrawLine 99,172,99,187
	SetDrawEnv linethick= 2,arrow= 1,arrowfat= 0.8
	DrawLine 131,172,131,187
	SetDrawEnv linethick= 2,arrow= 1,arrowfat= 0.8
	DrawLine 131,230,131,245
	SetDrawEnv linethick= 2,arrow= 1,arrowfat= 0.8
	DrawLine 99,230,99,245
	SetDrawEnv linethick= 2,arrow= 1,arrowfat= 0.8
	DrawLine 117,270,117,310
	SetDrawEnv linethick= 2
	DrawLine 72,269,177,269
	SetDrawEnv fsize= 16
	DrawText 15,101,"Fitting the edges and calc. IP"
	DrawLine 226,6,226,501
	SetDrawEnv dash= 3
	DrawLine 233,78,447,78
	DrawText 242,126,"Put Cursors(A, B) around the Peak."
	SetDrawEnv fsize= 16
	DrawText 238,25,"\\f01Analyze LEIPS spectra "
	DrawLine -4.23751456626014,0,-4.23751456626014,1
	SetDrawEnv textrot= -90
	DrawText -4.23751456626014,0.5,"Vacuum level"
	DrawLine -7.88751456626014,195.468301391602,-4.23751456626014,195.468301391602
	DrawLine -4.23751456626014,0,-4.23751456626014,1
	SetDrawEnv textrot= -90
	DrawText -4.23751456626014,0.5,"Vacuum level"
	DrawLine -7.88751456626014,195.468301391602,-4.23751456626014,195.468301391602
	DrawLine -4.23751456626014,0,-4.23751456626014,1
	SetDrawEnv textrot= -90
	DrawText -4.23751456626014,0.5,"Vacuum level"
	DrawLine -7.88751456626014,195.468301391602,-4.23751456626014,195.468301391602
	DrawLine -4.23751456626014,0,-4.23751456626014,1
	SetDrawEnv textrot= -90
	DrawText -4.23751456626014,0.5,"Vacuum level"
	DrawLine -7.88751456626014,195.468301391602,-4.23751456626014,195.468301391602
	DrawLine -4.23751456626014,0,-4.23751456626014,1
	SetDrawEnv textrot= -90
	DrawText -4.23751456626014,0.5,"Vacuum level"
	DrawLine -7.88751456626014,195.468301391602,-4.23751456626014,195.468301391602
	SetDrawEnv textrot= -90
	DrawText -4.23751456626014,0.5,"Vacuum level"
	DrawLine -7.88751456626014,195.468301391602,-4.23751456626014,195.468301391602
	DrawText 244,382,"Cursor(A, B)"
	DrawText 347,382,"Cursor(C, D)"
	DrawLine 445,8,445,497
	SetDrawEnv fsize= 16
	DrawText 451,25,"\\f01Create UPS-LEIPS graph"
	SetDrawEnv fsize= 14
	DrawText 455,148,"① Click VB graph\r② Click LEIPS vs. Evac graph"
	SetDrawEnv linethick= 2
	DrawLine 295,403,400,403
	SetDrawEnv linethick= 2,arrow= 1,arrowfat= 0.8
	DrawLine 340,406,340,432
	SetDrawEnv fsize= 16
	DrawText 458,218,"\\f01UPS spectra analysis"
	DrawLine 455,196,657,196
	DrawText 458,277,"Input the parameters in the table."
	DrawText 458,337,"Sample name:"
	DrawLine 455,457,657,457
	SetDrawEnv fsize= 16
	DrawText 458,479,"Put cursors on active graph."
	DrawLine 455,362,657,362
	SetDrawEnv fsize= 16
	DrawText 456,385,"\\f01REELS analysis"
	Button button0,pos={16.00,130.00},size={95.00,40.00},proc=ButtonProc_1_VP,title="VBM edge"
	Button button0,fSize=15,fColor=(65535,65535,65535)
	Button button1,pos={16.00,190.00},size={95.00,40.00},proc=ButtonProc_2_VP,title="BG(VBM)"
	Button button1,fSize=15
	Button button2,pos={16.00,248.00},size={95.00,40.00},proc=ButtonProc_VBM_VP,title="Calc VBM"
	Button button2,fSize=16
	Button button3,pos={16.00,31.00},size={200.00,40.00},proc=ButtonProc_3_VP,title="Load UPS spectra (*.csv)"
	Button button3,fSize=16,fColor=(65535,65535,65535)
	Button button4,pos={16.00,393.00},size={200.00,40.00},proc=ButtonProc_4_VP,title="Change style \\Z12(+S hide Y Axis)"
	Button button4,fSize=15
	Button button5,pos={123.00,478.00},size={95.00,20.00},proc=ButtonProc_5_VP,title="Y exp(1%)"
	Button button5,fSize=13
	Button button6,pos={17.00,478.00},size={95.00,20.00},proc=ButtonProc_6_VP,title="X exp(1%)"
	Button button6,fSize=13
	Button button7,pos={121.00,130.00},size={95.00,40.00},proc=ButtonProc_1_2_VP,title="Cut-off edge"
	Button button7,fSize=15,fColor=(65535,65535,65535)
	Button button8,pos={121.00,190.00},size={95.00,40.00},proc=ButtonProc_2_2_VP,title="BG(Cut-off)"
	Button button8,fSize=15
	Button button9,pos={122.00,248.00},size={95.00,40.00},proc=ButtonProc_Ecut_VP,title="Calc Cut-off"
	Button button9,fSize=16
	Button button03,pos={16.00,318.00},size={200.00,40.00},proc=ButtonProc_IP_VP,title="Calculate IP"
	Button button03,fSize=16
	Button button05,pos={16.00,437.00},size={200.00,40.00},proc=ButtonProc_extract_VP,title="Extract EVBM, Ecut-0ff, IP"
	Button button05,fSize=15
	Button button_LEIPS_load,pos={237.00,31.00},size={200.00,40.00},proc=ButtonProc_LEIPS_load,title="Load LEET,LEET(der),LEIPS\n(+Shift load only LEIPS)"
	Button button_LEIPS_load,fSize=15,fColor=(65535,65535,65535)
	Button button01_LEET_der_fitting,pos={240.00,130.00},size={197.00,40.00},proc=ButtonProc_fitting_EpeakofLEETder_VP,title="Fitting: \\f02E\\f00\\Bpeak\\M of LEET(der)"
	Button button01_LEET_der_fitting,fSize=15,fColor=(65535,65535,65535)
	PopupMenu popup_bandpass,pos={242.00,81.00},size={196.00,23.00},proc=PopMenuProc_bandpass_VP,title="Bandpass filter:"
	PopupMenu popup_bandpass,fSize=14
	PopupMenu popup_bandpass,mode=1,popvalue="1_4.77 eV",value= #"\"1_4.77 eV;2_4.43 eV;3_4.35 eV;4_3.65 eV;5_4.88 eV;6_5.79 eV;7_3.70 eV\""
	SetVariable setvar_sample_name,pos={240.00,208.00},size={200.00,27.00},title="\\f02E\\f00\\B\\Z16vac. \\M\\Z16(V): "
	SetVariable setvar_sample_name,fSize=16
	SetVariable setvar_sample_name,limits={-inf,inf,0},value= root:Macro_VP:Evac_LEET_der
	Button button01_LEET_der_fitting1,pos={240.00,247.00},size={197.00,40.00},proc=ButtonProc_draw_Evac_VP,title="Draw the line of \\f02E\\f00\\Bvac.\\M "
	Button button01_LEET_der_fitting1,fSize=16,fColor=(65535,65535,65535)
	SetVariable setvar_sample_name1,pos={240.00,177.00},size={200.00,27.00},title="\\f02E\\f00\\B\\Z16peak \\M\\Z16(V):"
	SetVariable setvar_sample_name1,fSize=16
	SetVariable setvar_sample_name1,limits={-inf,inf,0},value= root:Macro_VP:W_coef_Epeak_LEET_der[2]
	Button button01_LEET_der_fitting2,pos={240.00,327.00},size={197.00,40.00},proc=ButtonProc_convert_Evac_VP,title="LEIPS: convert \\f02V\\B\\f00bias\\M → \\f02E\\B\\f00vac."
	Button button01_LEET_der_fitting2,fSize=15,fColor=(65535,65535,65535)
	SetVariable setvar_plot_num_VP,pos={241.00,289.00},size={180.00,33.00},title="Order of LEIPS wave\n on current Graph : "
	SetVariable setvar_plot_num_VP,fSize=12,value= root:Macro_VP:No_of_LEIPS_wave
	Button button01_LEET_der_fitting3,pos={240.00,434.00},size={197.00,40.00},proc=ButtonProc_calcEA_VP,title="Calculate EA"
	Button button01_LEET_der_fitting3,fSize=16,fColor=(65535,65535,65535)
	Button button01_forCBMedge,pos={238.00,381.00},size={90.00,40.00},proc=ButtonProc_1_VP,title="CBM edge"
	Button button01_forCBMedge,fSize=15,fColor=(65535,65535,65535)
	Button button02_forBGofLEIPS,pos={348.00,382.00},size={90.00,40.00},proc=ButtonProc_REELS_BG_VP,title="BG(LEIPS)"
	Button button02_forBGofLEIPS,fSize=15
	SetVariable setvar_sample_name2,pos={456.00,32.00},size={200.00,26.00},title="\\f02E\\f00\\B\\Z15F\\M−\\f02E\\f00\\B\\Z15VBM \\M\\Z15(eV):"
	SetVariable setvar_sample_name2,fSize=15
	SetVariable setvar_sample_name2,limits={-inf,inf,0},value= root:Macro_VP:EF_minus_EVBM_UPSLEIPS
	SetVariable setvar_sample_name3,pos={456.00,62.00},size={200.00,23.00},title="IP (eV): "
	SetVariable setvar_sample_name3,fSize=16
	SetVariable setvar_sample_name3,limits={-inf,inf,0},value= root:Macro_VP:IP_UPSLEIPS
	SetVariable setvar_sample_name4,pos={456.00,90.00},size={200.00,23.00},title="EA (eV):"
	SetVariable setvar_sample_name4,fSize=16
	SetVariable setvar_sample_name4,limits={-inf,inf,0},value= root:Macro_VP:EA_UPSLEIPS
	SetVariable setvar_sample_name5,pos={18.00,292.00},size={85.00,20.00},title=" "
	SetVariable setvar_sample_name5,fSize=14
	SetVariable setvar_sample_name5,limits={-inf,inf,0},value= root:Macro_VP:VBM_UPS
	SetVariable setvar_sample_name6,pos={133.00,292.00},size={85.00,20.00},title=" "
	SetVariable setvar_sample_name6,fSize=14
	SetVariable setvar_sample_name6,limits={-inf,inf,0},value= root:Macro_VP:Ecutoff_UPS
	SetVariable setvar_sample_name7,pos={19.00,360.00},size={200.00,23.00},title=" IP (eV):"
	SetVariable setvar_sample_name7,fSize=16
	SetVariable setvar_sample_name7,limits={-inf,inf,0},value= root:Macro_VP:IP_UPS
	SetVariable setvar_sample_name8,pos={239.00,477.00},size={200.00,23.00},title=" EA (eV):"
	SetVariable setvar_sample_name8,fSize=16
	SetVariable setvar_sample_name8,limits={-inf,inf,0},value= root:Macro_VP:EA_LEIPS
	Button button01_LEET_der_fitting4,pos={456.00,151.00},size={197.00,40.00},proc=ButtonProc_create_UPSLEIPS_grpah,title="Create UPS-LEIPS graph."
	Button button01_LEET_der_fitting4,fSize=16,fColor=(65535,65535,65535)
	Button button01_initialize_UPS_analysis,pos={456.00,219.00},size={197.00,40.00},proc=ButtonProc_initialize_UPS_analysis_VP,title="Initialize UPS analysis table."
	Button button01_initialize_UPS_analysis,fSize=14,fColor=(65535,65535,65535)
	Button button01_analyse_UPS_parameter,pos={456.00,278.00},size={197.00,40.00},proc=ButtonProc_analyze_UPS_spectra_VP,title="Plot E\\BVBM\\M, E\\Bcut-off\\M, IP vs E\\Bvac.\\M."
	Button button01_analyse_UPS_parameter,fSize=14,fColor=(65535,65535,65535)
	SetVariable setvar_sample_name_UPS_analysis_VP,pos={458.00,339.00},size={200.00,17.00},proc=SetVarProc_UPS_analysis_VP,title=" "
	SetVariable setvar_sample_name_UPS_analysis_VP,fSize=11
	SetVariable setvar_sample_name_UPS_analysis_VP,limits={-inf,inf,0},value= root:Macro_VP:UPS_analysis:sample_name
	Button button_for_IP_cursor_VP,pos={503.00,481.00},size={50.00,20.00},proc=ButtonProc_for_IP_fitting_VP,title="IP"
	Button button_for_IP_cursor_VP,fSize=13
	Button button_for_VB_cursor_VP,pos={450.00,481.00},size={50.00,20.00},proc=ButtonProc_for_VB_fitting_VP,title="VB"
	Button button_for_VB_cursor_VP,fSize=13
	Button button_for_LEIPS_fitting_VP,pos={556.00,481.00},size={50.00,20.00},proc=ButtonProc_for_LEIPS_fitting,title="LEIPS"
	Button button_for_LEIPS_fitting_VP,fSize=13
	Button button_for_REELS_style_VP,pos={454.00,407.00},size={100.00,20.00},proc=ButtonProc_for_REELS_style,title=" \\JL② Graph style"
	Button button_for_REELS_style_VP,fSize=13
	Button button_for_REELS_fitting_VP1,pos={558.00,430.00},size={100.00,20.00},proc=ButtonProc_for_REELS_fitting,title="⑤ Band Gap "
	Button button_for_REELS_fitting_VP1,fSize=13
	Button button_for_REELS,pos={454.00,386.00},size={100.00,20.00},proc=ButtonProc_3_VP,title="① Load (*.csv)"
	Button button_for_REELS,fSize=13
	Button button_for_VBM_edge,pos={560.00,384.00},size={100.00,20.00},proc=ButtonProc_1_VP,title="③ Onset Edge"
	Button button_for_VBM_edge,fSize=13
	Button button_for_REELS_BG,pos={559.00,407.00},size={100.00,20.00},proc=ButtonProc_REELS_BG_VP,title="④ BG(+S Hol.)"
	Button button_for_REELS_BG,fSize=13
	SetVariable setvar_Eg_for_REELS,pos={454.00,431.00},size={100.00,21.00},title="\\f02E\\f00\\B\\Z12g\\M (eV):"
	SetVariable setvar_Eg_for_REELS,fSize=12
	SetVariable setvar_Eg_for_REELS,limits={-inf,inf,0},value= root:Macro_VP:Eg_REELS
	Button button_for_REELS_cursor_VP1,pos={609.00,481.00},size={50.00,20.00},proc=ButtonProc_forREELS_cursor,title="REELS"
	Button button_for_REELS_cursor_VP1,fSize=13
EndMacro

Function ButtonProc_3_VP(ctrlName) : ButtonControl
	String ctrlName
	Execute("XPSload_VP()")
End

Function ButtonProc_4_VP(ctrlName) : ButtonControl
	String ctrlName
	graphstyle_VP()
	Variable keys = GetKeyState(0)
	if (keys == 4)
		ModifyGraph noLabel(left)=1
		ModifyGraph margin(left)=31		
	else
	endif
End

Function ButtonProc_5_VP(ctrlName) : ButtonControl
	String ctrlName
	GetAxis/Q left
	variable Ymin=V_min,Ymax=V_max
	variable Ywidth=Ymax-Ymin
	Ymin= V_min-Ywidth*0.01
	Ymax= V_max+Ywidth*0.01
	setaxis left Ymin,Ymax
End

Function ButtonProc_6_VP(ctrlName) : ButtonControl
	String ctrlName
	GetAxis/Q bottom
	variable Ymin=V_min,Ymax=V_max
	variable Ywidth=Ymax-Ymin
	Ymin= V_min-Ywidth*0.01
	Ymax= V_max+Ywidth*0.01
	setaxis bottom Ymin,Ymax
End

Function ButtonProc_IP_VP(ctrlName) : ButtonControl
	String ctrlName
	calc_IP_VP()
End

function extract_vaules_VP()

	string text1=WinRecreation(stringfromlist(0, winlist("*",";","win:1")),0)
	
	string text_label_VBM =grepList( text1,"label_VBM",0,"\r")
	
	string VBM_VP,Ecutoff,IP
	SplitString /E=("= ([-[:digit:].]+) eV") text_label_VBM, VBM_VP
	print "VBM: "+ VBM_VP+" eV"
	
	string text_label_cutoff =grepList( text1,"label_Ecutoff",0,"\r")
	SplitString /E=("= ([-[:digit:].]+) eV") text_label_cutoff, Ecutoff
	print "Ecut-off: " + Ecutoff + " eV"

	string text_label_IP =grepList( text1,"label_IP",0,"\r")
	SplitString /E=("= ([-[:digit:].]+) eV") text_label_IP, IP
	print "IP: "+ IP + " eV"
	
	if(cmpstr(Ecutoff,"") ==0)
		PutScrapText VBM_VP
	else
		PutScrapText VBM_VP+","+Ecutoff+","+IP
	endif
end


Function ButtonProc_extract_VP(ctrlName) : ButtonControl
	String ctrlName
	extract_vaules_VP()
End


function graph_style_LEET_VP()
	graphstyle_VP()
	SetAxis/A bottom
	Label bottom "\\Z16\\f01Applied Bias\\f03 V\\f01\\Bbias\\f01\\M\\Z16 / V"
	ModifyGraph manTick(bottom)={0,1,0,0},manMinor(bottom)={1,50}
end


function count_word(string object_string, string match_char )

	variable i=0
	variable num_of_match_char=0
	do
		if(cmpstr(object_string[i],match_char)==0)
			num_of_match_char++
		endif
		i++
	while( cmpstr(object_string[i],"")!=0)

	return num_of_match_char	
end

function format_filename_VP(string &Filename)
	Filename = ParseFilePath(0, Filename , ":",  1, 0 )
	variable num_of_period =count_word(Filename,".")
	
	Filename = replaceString(".", Filename, "_", 1, num_of_period-1)
	Filename = replaceString("-", Filename, "", 1, inf)
	Filename = replaceString(" ", Filename, "_", 1, inf)
	Filename = replaceString("(", Filename, "_", 1, inf)
	Filename = replaceString(")", Filename, "_", 1, inf)
	Filename = replaceString("-", Filename, "_", 1, inf)
	Filename = ParseFilePath(0, Filename , ".",  0, 0 )
	Filename = replaceString("__", Filename, "_", 1, inf)
	if (GrepString(Filename[0],"[0-9]"))
		Filename ="a"+Filename
	Endif

end

function LEIPS_LEET_load_VP(is_LEET_der)
	variable is_LEET_der
	SVAR xl = root:Macro_VP:Xlist
	SVAR yl = root:Macro_VP:Ylist
	
	SetDataFolder root:
	String Filename=""
	String Filepath=""
	String columnInfoStr =""
	
	Variable a 
	String fileFilters = "csv file :.csv;"
	OPEN/D/R/F=fileFilters/Z=2 a
	Filename = S_fileName
	Filepath = S_fileName
 
	if(cmpstr(Filename,"")==0) 
		abort
	Endif
  	
	format_filename_VP(Filename)

	columnInfoStr +="N="+Filename+";"
	
	DFREF staging=NewFreeDataFolder()
	SetDataFolder staging
	LoadWave/A/Q/J/K=2/V={"","\t,",0,0}/B=columnInfoStr Filepath
	print "output "+Filename

	 
	Wave/T Fname=$(Filename)
	Make/FREE/D/N=0 checkX,checkY,checkStarts,checkCounts
	Make/FREE/T/N=0 checkRegions
	if (VP_ParseBlocks(Fname,checkX,checkY,checkRegions,checkStarts,checkCounts)<0)
		SetDataFolder root:
		Abort "Invalid spectrum CSV. No spectra were imported."
	endif
	SetDataFolder root:
	NewDataFolder/O/S $Filename
	Variable status=VP_ImportBlocks(Fname,Filename,is_LEET_der,1)
	KillWaves Fname
	if (status<0)
		Abort "Invalid spectrum CSV: expected five header rows and at least two finite X,Y points per region. No spectra were imported."
	endif
End

function get_last_wave_ref_for_VP(wave_last_Y_wave,wave_last_X_wave)
	wave &wave_last_Y_wave
	wave &wave_last_X_wave
	string trace_list =traceNameList("",";",1)
	variable num_of_wave = itemsinlist(trace_list)
	string name_last_mImZ_wave = stringfromlist(num_of_wave-1,trace_list)

	wave wave_last_Y_wave =TraceNameToWaveRef("",name_last_mImZ_wave)
	
	Wave wave_last_X_wave=XWaveRefFromTrace("",name_last_mImZ_wave)
end


function Load_LEET_LEET_der_LEIPS()
	
	//load LEET spectrum
	LEIPS_LEET_load_VP(0)
	wave/Z X_wave_LEET
	wave/Z Y_wave_LEET
	get_last_wave_ref_for_VP(Y_wave_LEET,X_wave_LEET)
	
	//load LEET_der spectrum
	LEIPS_LEET_load_VP(1)
	wave/Z X_wave_LEET_der
	wave/Z Y_wave_LEET_der
	get_last_wave_ref_for_VP(Y_wave_LEET_der,X_wave_LEET_der)		
	
	//load LEIPS spectrum
	LEIPS_LEET_load_VP(0)
	wave/Z X_wave_LEIPS
	wave/Z Y_wave_LEIPS
	get_last_wave_ref_for_VP(Y_wave_LEIPS,X_wave_LEIPS)	
	
	Display /W=(36,311,730,769)
	appendtograph Y_wave_LEET vs X_wave_LEET
	appendtograph Y_wave_LEET_der vs X_wave_LEET_der
	appendtograph/R Y_wave_LEIPS vs X_wave_LEIPS
	graph_style_LEET_LEETder_LEIPS()
	
	variable left_max=wavemax(Y_wave_LEET)
	variable left_max2=wavemax(Y_wave_LEET_der)
	if(left_max <= left_max2)
		left_max = left_max2
	endif
	SetAxis left *,left_max*1.2
	
	variable right_max=wavemax(Y_wave_LEIPS)
	SetAxis right *,right_max*1.2

	
	variable index_Y_max=VP_PeakIndex(Y_wave_LEET_der)
	Cursor/P A, $(stringfromlist(1, tracenameList("",";",1+4))),VP_ClampPoint(index_Y_max-7,numpnts(Y_wave_LEET_der))
	Cursor/P B, $(stringfromlist(1, tracenameList("",";",1+4))),VP_ClampPoint(index_Y_max+7,numpnts(Y_wave_LEET_der))
	
end


function get_index_from_value(wave wave_data,variable search_value)
	
	variable index=0
	variable num_of_index=numpnts(wave_data)
	for(index=0;index<num_of_index;index++)
		
		if(wave_data[index] == search_value)
			return index
		endif
	
	endfor
	
	return -1 
	
end

Function ButtonProc_LEIPS_load(ctrlName) : ButtonControl
	String ctrlName
	Variable keys = GetKeyState(0)
	
	if (keys == 4)
		XPSload1_VP()
		graph_style_LEET_VP()
	else 
		Load_LEET_LEET_der_LEIPS()
		
	endif
End


function graph_style_LEET_LEETder_LEIPS()
	graph_style_LEET_VP()
	ModifyGraph rgb[0]=(2,39321,1),rgb[1]=(1,16019,65535),rgb[2]=(65535,0,0)
	ModifyGraph expand=2
	Label right "\\Z16\\f01\n Intensity / a.u. "
	ModifyGraph margin(right)=60
	TextBox/C/N=text_LEIPS/F=0/A=LC/X=80.00/Y=41.00 "\\K(65535,0,0)LEIPS"
	TextBox/C/N=text_LEET/F=0/A=LC/X=40.00/Y=41.00 "\\K(2,39321,1)LEET"
	TextBox/C/N=text_LEET_der/F=0/A=LC/X=3.00/Y=41.00 "\\K(1,16019,65535)LEET(der)"
end

function fitgauss_forEvac_VP()
	Variable p1,p2
	if (VP_ValidateCursors("A","B",5,p1,p2)<0)
		Abort "LEET peak fit requires five finite points on the same source Y/X trace."
	endif
	Wave source=CsrWaveRef(A)
	Wave/Z sourceX=CsrXWaveRef(A)
	Make/FREE/D/N=4 coefficients
	Variable V_fitError=0,V_fitQuitReason=0
	if (WaveExists(sourceX))
		CurveFit/Q/N gauss,kwCWave=coefficients source[p1,p2] /X=sourceX
	else
		CurveFit/Q/N gauss,kwCWave=coefficients source[p1,p2]
	endif
	if (V_fitError || V_fitQuitReason || numtype(coefficients[0]) || numtype(coefficients[1]) || numtype(coefficients[2]) || numtype(coefficients[3]) || coefficients[3]==0)
		Abort "LEET peak fit failed. Existing Evac and coefficients were preserved."
	endif
	Duplicate/O coefficients,root:Macro_VP:W_coef_Epeak_LEET_der
	Wave stored=root:Macro_VP:W_coef_Epeak_LEET_der
	Note/K stored,"VP_source="+GetWavesDataFolder(source,2)+";VP_kind=LEET_peak;"
	DFREF folder=GetWavesDataFolderDFR(source)
	String fitname=CleanupName("fit_"+NameOfWave(source),0)
	Variable xmin=pnt2x(source,p1),xmax=pnt2x(source,p2)
	if (WaveExists(sourceX))
		xmin=sourceX[p1]; xmax=sourceX[p2]
	endif
	Make/D/O/N=200 folder:$fitname
	Wave fit=folder:$fitname
	SetScale/I x xmin,xmax,"",fit
	fit=coefficients[0]+coefficients[1]*exp(-((x-coefficients[2])/coefficients[3])^2)
	Note/K fit,"VP_source="+GetWavesDataFolder(source,2)+";VP_kind=LEET_peak;"
	if (WhichListItem(fitname,TraceNameList("",";",1))<0)
		AppendToGraph fit
	endif
	ModifyGraph rgb($fitname)=(65535,0,0),hideTrace($fitname)=0
	Calc_Evac_VP()
End

Function ButtonProc_fitting_EpeakofLEETder_VP(ctrlName) : ButtonControl
	String ctrlName
	fitgauss_forEvac_VP()
End

Function Calc_Evac_VP() 
	NVAR type_bandpass=root:Macro_VP:type_bandpass_filter
	wave W_coef = root:Macro_VP:W_coef_Epeak_LEET_der
	NVAR Evac_LEET_der=root:Macro_VP:Evac_LEET_der
	if (numpnts(W_coef)<3 || numtype(W_coef[2]))
		Abort "A valid LEET peak fit is required."
	endif
	Evac_LEET_der =get_energy_of_bandpassfilter(type_bandpass)+W_coef[2]
	Variable/G root:Macro_VP:VP_Evac_valid=1
	String/G root:Macro_VP:VP_Evac_source=StringByKey("VP_source",note(W_coef),"=",";")
End


function get_energy_of_bandpassfilter(variable type)	
	switch(type)	// numeric switch
		case 1:	// execute if case matches expression
			return 4.77
		case 2:	// execute if case matches expression
			return 4.43		
		case 3:	// execute if case matches expression
			return 4.35				
		case 4:	// execute if case matches expression
			return 3.65		
		case 5:	// execute if case matches expression
			return 4.88		
		case 6:	// execute if case matches expression
			return 5.79		
		case 7:	// execute if case matches expression
			return 3.70		
		default:
			return -1
	endswitch

end


Function PopMenuProc_bandpass_VP(ctrlName,popNum,popStr) : PopupMenuControl
	String ctrlName
	Variable popNum
	String popStr
	NVAR type_bandpass=root:Macro_VP:type_bandpass_filter
	type_bandpass =popNum
	Calc_Evac_VP()
End


function ButtonProc_draw_Evac_VP(ctrlName) : ButtonControl
	String ctrlName
	draw_line_Evac_VP()
End


function draw_line_Evac_VP()
	
	NVAR type_bandpass=root:Macro_VP:type_bandpass_filter
	NVAR Evac_LEET_der=root:Macro_VP:Evac_LEET_der
	wave W_coef = root:Macro_VP:W_coef_Epeak_LEET_der
	
	variable Y_min =wavemin(CsrWaveRef(A))
	variable Y_max =wavemax(CsrWaveRef(A))*2
	variable X_min =W_coef[2]
	variable X_max =Evac_LEET_der
	string name_of_targetwindow=stringfromlist(0, winlist("*",";","win:1"))
	ModifyGraph hideTrace[3]=1
	DrawAction/W=$(name_of_targetwindow) delete
	
	ShowTools/A/W=$(name_of_targetwindow) arrow
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,dash= 3
	DrawLine/W=$(name_of_targetwindow) X_max,0.17,X_max,1

	ShowTools/A/W=$(name_of_targetwindow) arrow
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,dash= 3
	DrawLine/W=$(name_of_targetwindow) X_min,0.17,X_min,1
	
	SetDrawEnv/W=$(name_of_targetwindow) textrot= -90
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,textyjust= 1,textrot= -90,fsize=11
	
	string text_for_Evac="  Vacuum level ("+num2str_for_VP( round(Evac_LEET_der*100)*0.01,"%.2f")+" eV)"
	text_for_Evac= ReplaceString("-",text_for_Evac, "−")
	DrawText/W=$(name_of_targetwindow) X_max,0.5,text_for_Evac
	
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= left,arrow= 1;DelayUpdate
	DrawLine/W=$(name_of_targetwindow) X_min,Y_max*0.85/2,X_max,Y_max*0.85/2
	
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= left,textxjust= 1
	DrawText/W=$(name_of_targetwindow) (X_min+X_max)/2,Y_max*0.85/2,"+"+num2str_for_VP(get_energy_of_bandpassfilter(type_bandpass),"%.2f")+" eV"
	HideTools/A/W=$(name_of_targetwindow)
	
	variable X_graph_max=get_max_value_of_axis(0)
	variable X_graph_max2=Evac_LEET_der+0.5
	if(X_graph_max >X_graph_max2)
		SetAxis bottom *,X_graph_max
	else
		SetAxis bottom *,X_graph_max2
	endif
end


function convert_Vbias_to_Evac_and_draw_graph(variable order_of_waves)
	NVAR Evac_LEET_der=root:Macro_VP:Evac_LEET_der
	string name_of_Yaxis = StringFromList(order_of_waves,traceNameList("",";",1+4),";")
	
	wave wave_Y_axis =TraceNameToWaveRef("",name_of_Yaxis)
	
	Wave/Z wave_X_axis=XWaveRefFromTrace("",name_of_Yaxis)
	if (!WaveExists(wave_X_axis))
		Abort "Selected spectrum has no explicit X wave."
	endif
	String name_of_X_axis=GetWavesDataFolder(wave_X_axis,2)
	
	string name_of_X_axis_vsEvac =name_of_X_axis+"_vsEvac"
	duplicate/O wave_X_axis,$(name_of_X_axis_vsEvac)
	
	wave wave_of_X_axis_vsEvac =$(name_of_X_axis_vsEvac)
	
	wave_of_X_axis_vsEvac *=-1
	wave_of_X_axis_vsEvac +=Evac_LEET_der
	
	Struct Rect graph_pos		
	calc_graph_position(graph_pos)
	
	Display /W=(graph_pos.left,graph_pos.top,graph_pos.right,graph_pos.bottom) wave_Y_axis vs wave_of_X_axis_vsEvac
	graph_style_LEET_VP()
	Label bottom "\\Z16\\f01Energy from \\f03E\\B\\Z16\\f01vac.\\M\\Z16\\f01 / eV"
	SetAxis/A/R bottom
	TextBox/C/N=text0/F=0/A=LC/X=3.00/Y=40.00 "\f01LEIPS"
end


function get_max_value_of_axis(variable typ)
	
	variable V_max =0, V_Flag=0, V_min=0
	
	variable max_value =0
	
	if(typ==1)
		getaxis/Q left

	elseif(typ==2)
		getaxis/Q right
	else
		getaxis/Q bottom
	endif

	return V_max
end


function hide_Yaxis_forLEET_LEIPS()
	ModifyGraph noLabel(left)=1,noLabel(right)=1
	ModifyGraph margin(left)=28,margin(right)=28
end


Function ButtonProc_calcEA_VP(ctrlName) : ButtonControl
	String ctrlName
	calc_VBM_or_Ecutoff_or_EA(3)
End


function draw_UPSLEIPS_graph()
	Nvar EF_minus_EVBM_UPSLEIPS=root:Macro_VP:EF_minus_EVBM_UPSLEIPS
	NVAR IP_UPSLEIPS = root:Macro_VP:IP_UPSLEIPS
	variable value_of_shift = EF_minus_EVBM_UPSLEIPS -IP_UPSLEIPS
	
	string name_of_graph_LEIPS = stringfromlist(0, winlist("*",";","win:1"))
	string name_of_graph_VB = stringfromlist(1, winlist("*",";","win:1"))
	print name_of_graph_LEIPS;print name_of_graph_VB
	
	string Y_wave_name_VB =stringfromlist(0,traceNameList(name_of_graph_VB,";",1))
	wave wave_Y_VB =TraceNameToWaveRef(name_of_graph_VB,Y_wave_name_VB)
	wave wave_X_VB =XWaveRefFromTrace(name_of_graph_VB,Y_wave_name_VB)	

	string Y_wave_name_LEIPS =stringfromlist(0,traceNameList(name_of_graph_LEIPS,";",1))
	wave wave_Y_LEIPS =TraceNameToWaveRef(name_of_graph_LEIPS,Y_wave_name_LEIPS)
	wave wave_X_LEIPS =XWaveRefFromTrace(name_of_graph_LEIPS,Y_wave_name_LEIPS)
	
	Duplicate/O wave_X_LEIPS, $(GetWavesDataFolder(wave_X_LEIPS, 2)+"_UPSLEIPS")
	wave wave_X_UPSLEIPS =$(GetWavesDataFolder(wave_X_LEIPS, 2)+"_UPSLEIPS")
	wave_X_UPSLEIPS +=value_of_shift
	
	Display /W=(36,798,602,1256)
	appendtograph wave_Y_VB	vs wave_X_VB
	appendtograph/R wave_Y_LEIPS	vs wave_X_UPSLEIPS
	
	
	variable left_max=wavemax(wave_Y_VB)
	SetAxis left *,left_max*1.2
	variable right_max=wavemax(wave_Y_LEIPS)
	SetAxis right *,right_max*1.2
	
	ModifyGraph rgb($(Y_wave_name_VB))=(1,16019,65535)
	ModifyGraph rgb($(Y_wave_name_LEIPS))=(65535,0,0) 
	graph_style_UPSLEIPS()
	draw_line_UPSLEIPS()
end


function graph_style_UPSLEIPS()
	graphstyle_VP()
	
	ModifyGraph tick(left)=3,tick(right)=3,noLabel(left)=1,noLabel(right)=1
	ModifyGraph margin(left)=28,margin(right)=28
	ModifyGraph expand=2	
	ModifyGraph manTick(bottom)={0,2,0,0},manMinor(bottom)={1,0}
	Label bottom "\\Z16\\f01Energy relative to \\f03E\\f01\\BF\\M\\f01\\Z16 / eV"
	TextBox/C/N=text_LEIPS/F=0/A=LC/X=80.00/Y=41.00 "\\K(65535,0,0)LEIPS"
	TextBox/C/N=text_UPS/F=0/A=LC/X=3.00/Y=41.00 "\\K(1,16019,65535)UPS"
	SetAxis/R bottom 10,*	
end


function draw_line_UPSLEIPS()
	
	Nvar EF_minus_EVBM_UPSLEIPS=root:Macro_VP:EF_minus_EVBM_UPSLEIPS
	NVAR IP_UPSLEIPS = root:Macro_VP:IP_UPSLEIPS
	NVAR EA_UPSLEIPS = root:Macro_VP:EA_UPSLEIPS
	variable Evac_UPS=EF_minus_EVBM_UPSLEIPS-IP_UPSLEIPS
	variable EA_UPS = Evac_UPS+EA_UPSLEIPS
	
	string name_of_targetwindow=stringfromlist(0, winlist("*",";","win:1"))
	
	DrawAction/W=$(name_of_targetwindow) delete
	
	//Evac
	ShowTools/A/W=$(name_of_targetwindow) arrow
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,dash= 3
	DrawLine/W=$(name_of_targetwindow) Evac_UPS,0.15,Evac_UPS,1
	//Evac_note
	SetDrawEnv/W=$(name_of_targetwindow) textrot= -90
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,textyjust= 1,textrot= -90,fsize=10
	string text_for_Evac="Vacuum level ("+ num2str_for_VP(round((Evac_UPS)*100)*0.01,"%.2f")+" eV)"	
	text_for_Evac= ReplaceString("-",text_for_Evac, "−")
	DrawText/W=$(name_of_targetwindow) Evac_UPS,0.6,text_for_Evac
	
	//VBM
	ShowTools/A/W=$(name_of_targetwindow) arrow
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,dash= 3
	DrawLine/W=$(name_of_targetwindow) EF_minus_EVBM_UPSLEIPS,0.15,EF_minus_EVBM_UPSLEIPS,1
	
	//VBM_note
	SetDrawEnv/W=$(name_of_targetwindow) textrot= -90
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,textyjust= 1,textrot= -90,fsize=11
	string text_for_VBM="VBM"
	text_for_VBM= ReplaceString("-",text_for_VBM, "−")
	DrawText/W=$(name_of_targetwindow) EF_minus_EVBM_UPSLEIPS,0.7,text_for_VBM
	
	
	//IP
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,arrow= 1;DelayUpdate
	DrawLine/W=$(name_of_targetwindow) Evac_UPS,0.18,EF_minus_EVBM_UPSLEIPS,0.18
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,textxjust= 1,fsize=11
	DrawText/W=$(name_of_targetwindow) (Evac_UPS+EF_minus_EVBM_UPSLEIPS)/2,0.17,"IP= "+num2str_for_VP(round(IP_UPSLEIPS*100)*0.01,"%.2f")+" eV"

	//CBM
	ShowTools/A/W=$(name_of_targetwindow) arrow
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,dash= 3
	DrawLine/W=$(name_of_targetwindow) EA_UPS,0.35,EA_UPS,1
	
	//CBM_note
	SetDrawEnv/W=$(name_of_targetwindow) textrot= -90
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,textyjust= 1,textxjust= 2,textrot= -90,fsize=11
	string text_for_CBM="CBM"
	text_for_CBM= ReplaceString("-",text_for_CBM, "−")
	DrawText/W=$(name_of_targetwindow) EA_UPS,0.7,text_for_CBM
		
	//EA
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,arrow= 1;DelayUpdate
	DrawLine/W=$(name_of_targetwindow) Evac_UPS,0.35,EA_UPS,0.35
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,textxjust= 2,fsize=11
	DrawText/W=$(name_of_targetwindow) Evac_UPS,0.34,"EA= "+num2str_for_VP(round(EA_UPSLEIPS*100)*0.01,"%.2f")+" eV "		

	//bandgap
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,arrow= 3;DelayUpdate
	DrawLine/W=$(name_of_targetwindow) EF_minus_EVBM_UPSLEIPS,0.5,EA_UPS,0.5
	SetDrawEnv/W=$(name_of_targetwindow) xcoord= bottom,ycoord= prel,textxjust= 1,fsize=11
	DrawText/W=$(name_of_targetwindow) (EF_minus_EVBM_UPSLEIPS+EA_UPS)/2,0.49,"\f02E\B\f00g\M= "+num2str_for_VP(round((IP_UPSLEIPS-EA_UPSLEIPS)*100)*0.01,"%.2f")+" eV"	
		
	HideTools/A/W=$(name_of_targetwindow)
end


Function ButtonProc_create_UPSLEIPS_grpah(ctrlName) : ButtonControl
	String ctrlName
	draw_UPSLEIPS_graph()
End


//make_create_macro_text_allを前もって元のpxpで作っておく。
//load_waves_from_a_pxpでpxpを読み込む
//substitute_root_folderでrootフォルダ名を変える。
//text_waveをprocedure windowに貼る
function substitute_root_folder(wave/T textwave_of_creation_macro,string data_folder)
	variable length_of_wave = numpnts(textwave_of_creation_macro)
	
	variable index=0
	for(index=0;index<length_of_wave;index++)
		textwave_of_creation_macro[index] = replacestring("root:",textwave_of_creation_macro[index],data_folder)
	endfor
end


function load_waves_from_a_pxp()
	
	String fileList_VP = get_a_filepath_VP(".pxp")
	
	variable index =0
	string a_file_path =Stringfromlist(index,fileList_VP)
	string file_name = a_file_path
	format_filename_VP(file_name)
	
	setdatafolder root:
	
	newdataFolder/O/S $(file_name)
	LoadData/O=1/P=path_for_VP/Q/R/L=1 a_file_path // /L=7 -> all
	setdatafolder root:
end


Function/S get_filelist_VP(file_extension)
  	
	string file_extension 
	GetFileFolderInfo/D/Q/Z=2
	if (V_flag !=0)
		abort
		//return ""		                    // フォルダ選択ダイアログがキャンセルされたら終了
	endif			
	Newpath/Q/O path_for_VP S_path
	
	// Check mesurement device and load data
	String fileListBio = IndexedFile(path_for_VP, -1, file_extension)
	fileListBio = sortlist(fileListBio,";",16)
	return fileListBio
end


Function/S get_a_filepath_VP(fileFilters)
  	
	String fileFilters  
   
	String Filepath=""  	
	Variable a 
  	
	OPEN/D/R/F=fileFilters/Z=2 a
	if (V_flag !=0)
		return ""
	endif 
	String Filename = S_fileName
	get_filepath_from_S_filename_VP(Filename,Filepath)
 	
	Newpath/C/O path_for_VP, Filepath
 	
	print "Open the following file: ", Filename
	
	return Filename
end


function make_create_macro_text_all(string output_textwave_name)

	string graph_list = WinList("*", ";","WIN:1")
	string current_graph=""
	variable num_of_graph = itemsinlist(graph_list)
	make/O/T/N=0 $(output_textwave_name)
	wave wave_out_put =$(output_textwave_name)
	string text_buff=""
	variable index=0
	for(index=0;index<num_of_graph;index++)
		
		current_graph= stringfromlist(index,graph_list)
		make_create_macro_base(current_graph,wave_out_put)
	endfor
end


function make_a_create_macro_text(string graph_name,string output_textwave_name,string folder_name)
	make/O/T/N=0 $(output_textwave_name)
	wave wave_out_put =$(output_textwave_name)
	make_create_macro_base(graph_name,wave_out_put)
end


function make_create_macro_base(string graph_name,wave/T output_text_wave)
	string text_buff
	text_buff=WinRecreation(graph_name,0) 
	text_buff=ReplaceString("\t", text_buff, "")
	str_to_textwave(text_buff,output_text_wave,"\r")
end


function str_to_textwave(string text_str, wave/T output_text_wave,string splitchar)
	variable index=20
	variable index_before=0
	string char_buf=""
	variable length_of_wave=0
	variable index_writtern=0
	
	variable buffer_length=10
	
	variable length_of_str=strlen(text_str)
	string current_char=""
	
	
	for(index=0;index<length_of_str;index++)
		current_char =text_str[index,index]
		if( cmpstr(text_str[index,index],splitchar ) == 0)
			
			if(mod(index_writtern,buffer_length) ==0)
				insertpoints index_writtern,buffer_length,output_text_wave
			endif
			output_text_wave[index_writtern] =text_str[index_before,index-1]
			index_before =index+1
			index_writtern++
		endif
		
	endfor
	
	variable quotient = (index_writtern - mod(index_writtern,buffer_length))/buffer_length
	deletepoints index_writtern, (quotient+1)*buffer_length-index_writtern,output_text_wave
end


function initialize_UPS_analysis_VP()
	Newdatafolder/O root:Macro_VP:UPS_analysis
	VP_InitTables()

	wave Voltage_UPS_wave=root:Macro_VP:UPS_analysis:Voltage_UPS_wave
	wave EVBM_UPS_wave=root:Macro_VP:UPS_analysis:EVBM_UPS_wave
	wave Ecutoff_UPS_wave=root:Macro_VP:UPS_analysis:Ecutoff_UPS_wave
	wave IP_UPS_wave=root:Macro_VP:UPS_analysis:IP_UPS_wave
	wave Voltage_for_IP_UPS_wave =root:Macro_VP:UPS_analysis:Voltage_for_IP_UPS_wave	
	
	Edit/W=(5,53,510,253)/N=Table_UPS_analysis Voltage_UPS_wave,EVBM_UPS_wave,Voltage_for_IP_UPS_wave,Ecutoff_UPS_wave,IP_UPS_wave
end


function fit_UPS_analysis_VP()
	
	wave Voltage_UPS_wave=root:Macro_VP:UPS_analysis:Voltage_UPS_wave
	wave EVBM_UPS_wave=root:Macro_VP:UPS_analysis:EVBM_UPS_wave
	wave Ecutoff_UPS_wave=root:Macro_VP:UPS_analysis:Ecutoff_UPS_wave
	wave IP_UPS_wave=root:Macro_VP:UPS_analysis:IP_UPS_wave
	wave Voltage_for_IP_UPS_wave =root:Macro_VP:UPS_analysis:Voltage_for_IP_UPS_wave
		
	Make/O/WAVE/N=5 root:Macro_VP:wave_UPS_analysis
	Wave/wave wave_UPS_analysis =root:Macro_VP:wave_UPS_analysis
	
	wave_UPS_analysis[0] = Voltage_UPS_wave
	wave_UPS_analysis[1] = Voltage_for_IP_UPS_wave
	wave_UPS_analysis[2] = EVBM_UPS_wave
	wave_UPS_analysis[3] = Ecutoff_UPS_wave
	wave_UPS_analysis[4] = IP_UPS_wave
	
	make_graph_EVBM_vs_Bias(wave_UPS_analysis[2],wave_UPS_analysis[0])	
	fitting_UPSanalysis(wave_UPS_analysis[2],wave_UPS_analysis[0])
	
	make_graph_Ecutoff_vs_Bias(wave_UPS_analysis[3],wave_UPS_analysis[1])	
	fitting_UPSanalysis(wave_UPS_analysis[3],wave_UPS_analysis[1])
	
	make_graph_IP_vs_Bias(wave_UPS_analysis[4],wave_UPS_analysis[1])
	fitting_UPSanalysis(wave_UPS_analysis[4],wave_UPS_analysis[1])
end

	
function make_graph_Ecutoff_vs_Bias(wave wave_y, wave wave_x)
	SVAR Svar_sample_name = root:Macro_VP:UPS_analysis:sample_name
	Display /W=(300,436,607,663)
	AppendToGraph wave_y vs wave_x
	ModifyGraph margin(left)=48,margin(bottom)=42,expand=-1,gfSize=13,width=226.772
	ModifyGraph height=170.079
	ModifyGraph mode($(nameofwave(wave_y)))=3
	ModifyGraph marker($(nameofwave(wave_y)))=19
	ModifyGraph tick=2
	ModifyGraph mirror=1
	ModifyGraph nticks=10
	Label left "Binding energy  of \\f02E\\B\\f00cut-off\\M / eV"
	Label bottom "Applied Bias\\f02 E\\B\\f00bias\\M / V"
	SetAxis left *,20
	SetAxis bottom -12,0	
	TextBox/C/N=text_sample_name/F=0/B=1/A=LC/X=5.00/Y=40.00 Svar_sample_name
end


function make_graph_EVBM_vs_Bias(wave wave_y, wave wave_x)
	SVAR Svar_sample_name = root:Macro_VP:UPS_analysis:sample_name
	Display /W=(301,692,608,919) 
	AppendToGraph wave_y vs wave_x
	ModifyGraph margin(left)=48,margin(bottom)=42,expand=-1,gfSize=13,width=226.772
	ModifyGraph height=170.079
	ModifyGraph mode($(nameofwave(wave_y)))=3
	ModifyGraph marker($(nameofwave(wave_y)))=16
	ModifyGraph msize($(nameofwave(wave_y)))=3
	ModifyGraph tick=2
	ModifyGraph mirror=1
	ModifyGraph nticks=10
	Label left "Binding energy of \\f02E\\B\\f00VBM\\M / eV"
	Label bottom "Applied Bias\\f02 E\\B\\f00bias\\M / V"
	SetAxis left *,*
	SetAxis bottom -12,2	
	TextBox/C/N=text_sample_name/F=0/B=1/A=LC/X=5.00/Y=40.00 Svar_sample_name
end


function make_graph_IP_vs_Bias(wave wave_y, wave wave_x)
	SVAR Svar_sample_name = root:Macro_VP:UPS_analysis:sample_name
	Display /W=(305,948,612,1175) 
	AppendToGraph wave_y vs wave_x
	ModifyGraph margin(left)=48,margin(bottom)=42,expand=-1,gfSize=13,width=226.772
	ModifyGraph height=170.079
	ModifyGraph mode($(nameofwave(wave_y)))=3
	ModifyGraph marker($(nameofwave(wave_y)))=19
	ModifyGraph tick=2
	ModifyGraph mirror=1
	ModifyGraph nticks=10
	Label left "Ionization potential (IP) / eV"
	Label bottom "Applied Bias\\f02 E\\B\\f00bias\\M / V"
	SetAxis left 2,10
	SetAxis bottom -12,2	
	TextBox/C/N=text_sample_name/F=0/B=1/A=LC/X=5.00/Y=40.00 Svar_sample_name
end


function fitting_UPSanalysis(wave wave_y, wave wave_x)
	Make/FREE/D/N=0 fitX,fitY
	if (VP_FinitePairs(wave_y,wave_x,fitY,fitX)<3)
		Print "Skipped bias fit: at least three finite measurement pairs are required."
		return -1
	endif
	Make/FREE/D/N=2 wave_coef
	Variable V_fitError=0
	CurveFit/Q/N line,kwCWave=wave_coef fitY /X=fitX
	if (V_fitError)
		return -1
	endif
	Duplicate/O wave_coef,root:Macro_VP:UPS_analysis:wave_coef
	DFREF folder=GetWavesDataFolderDFR(wave_y)
	String fitName=CleanupName("fit_"+NameOfWave(wave_y),0)
	Variable xmin=WaveMin(fitX),xmax=WaveMax(fitX)
	Make/D/O/N=2 folder:$fitName
	Wave fit=folder:$fitName
	SetScale/I x xmin,xmax,"",fit
	fit=wave_coef[0]+wave_coef[1]*x
	if (WhichListItem(fitName,TraceNameList("",";",1))<0)
		AppendToGraph fit
	endif
	TextBox/C/N=text_fit/F=0/A=MC/X=9.25/Y=-32.94 "y = "+num2str(round(wave_coef[1]*1000)*0.001)+"x + "+num2str(round(wave_coef[0]*1000)*0.001)+ " eV"
	return 0
end


Function ButtonProc_initialize_UPS_analysis_VP(ctrlName) : ButtonControl
	String ctrlName
	initialize_UPS_analysis_VP()
End


Function ButtonProc_analyze_UPS_spectra_VP(ctrlName) : ButtonControl
	String ctrlName
	fit_UPS_analysis_VP()
End


Function SetVarProc_UPS_analysis_VP(ctrlName,varNum,varStr,varName) : SetVariableControl
	String ctrlName
	Variable varNum
	String varStr
	String varName
	SVAR Svar_sample_name = root:Macro_VP:UPS_analysis:sample_name
	TextBox/C/N=text_sample_name/F=0/B=1/A=LC/X=5.00/Y=40.00 Svar_sample_name
End


function put_cursor_for_VB_fitting()
	showinfo/CP={0,1}
	VP_PlaceCursor("A",0,900)
	VP_PlaceCursor("B",0,960)
	VP_PlaceCursor("C",0,1500)
	VP_PlaceCursor("D",0,1800)
end


function put_cursor_for_IP_fitting()
	showinfo/CP={0,1,2,3}
	VP_PlaceCursor("A",0,1800)
	VP_PlaceCursor("B",0,1900)
	VP_PlaceCursor("C",0,2400)
	VP_PlaceCursor("D",0,2800)
	VP_PlaceCursor("E",0,780)
	VP_PlaceCursor("F",0,800)
	VP_PlaceCursor("G",0,300)
	VP_PlaceCursor("H",0,500)
end


function put_cursor_for_REELS_fitting()
	showinfo/CP={0,1}
	VP_PlaceCursor("A",0,242)
	VP_PlaceCursor("B",0,232)
	VP_PlaceCursor("C",0,264)
	VP_PlaceCursor("D",0,271)
end


function put_cursor_for_LEIPS_fitting()
	showinfo/CP={0,1}
	VP_PlaceCursor("A",0,100)
	VP_PlaceCursor("B",0,130)
	VP_PlaceCursor("C",0,5)
	VP_PlaceCursor("D",0,20)
end


Function ButtonProc_for_VB_fitting_VP(ctrlName) : ButtonControl
	String ctrlName
	put_cursor_for_VB_fitting()
End


Function ButtonProc_for_IP_fitting_VP(ctrlName) : ButtonControl
	String ctrlName
	put_cursor_for_IP_fitting()
End


Function ButtonProc_for_LEIPS_fitting(ctrlName) : ButtonControl
	String ctrlName
	put_cursor_for_LEIPS_fitting()
End


Function ButtonProc_for_REELS_style(ctrlName) : ButtonControl
	String ctrlName
	Variable keys = GetKeyState(0)
	if (keys == 4)
		change_Ek_to_Eloss_REELS()
	else
		graph_style_REELS()
	endif
End

function graph_style_REELS()
	graphstyle_VP()
	SetAxis/A bottom
	Label bottom "\\Z16\\f01Kinetic Energy / eV"
end


Function ButtonProc_for_REELS_fitting(ctrlName) : ButtonControl
	String ctrlName
	calc_VBM_or_Ecutoff_or_EA(4)
End


function change_Ek_to_Eloss_REELS()
	Struct Rect graph_pos		
	calc_graph_position(graph_pos)

	string Y_wave_name_REELS =stringfromlist(0,traceNameList("",";",1))
	wave wave_Y_REELS =TraceNameToWaveRef("",Y_wave_name_REELS)
	wave wave_X_REELS =XWaveRefFromTrace("",Y_wave_name_REELS)	
	duplicate/O wave_X_REELS, $(GetWavesDataFolder(wave_X_REELS, 1)+nameofwave(wave_X_REELS)+"_Eloss")
	
	wave wave_X_VB_loss=$(GetWavesDataFolder(wave_X_REELS, 1)+nameofwave(wave_X_REELS)+"_Eloss")
	
	wave_X_VB_loss -=1000
	wave_X_VB_loss *=-1
	
	Display /W=(graph_pos.left,graph_pos.top,graph_pos.right,graph_pos.bottom)
	appendtograph wave_Y_REELS vs wave_X_VB_loss
	graph_style_REELS()
	SetAxis/A/R bottom
	Label bottom "\\Z16\\f01Electron loss energy / eV"
	TextBox/C/N=text_REELS/F=0/A=LC/X=3.00/Y=41.00 "\\f01REELS"
	ModifyGraph noLabel(left)=1
	ModifyGraph margin(left)=28
	ModifyGraph margin(right)=28

	put_cursor_for_REELS_fitting()
end


function calc_graph_position( Struct Rect &graph_pos)
	 
	NVAR count_of_plot = root:Macro_VP:plotn	
	variable yp=floor((count_of_plot)/6)+1
	
	variable xp=mod(count_of_plot,6)+1
	
	graph_pos.left=322*(xp-1)
	graph_pos.top=53+258*(yp-1)
	graph_pos.right=321+322*(xp-1)
	graph_pos.bottom=282+258*(yp-1)
	count_of_plot+=1
end


function get_filepath_from_S_filename_VP(name_S_filename, out_put_path)
	string name_S_filename 
	string &out_put_path
	string last_part = ParseFilePath(0, name_S_filename, ":", 1, 0)
	
	variable len_of_last_part =strlen(last_part)+1

	out_put_path =name_S_filename[0,strlen(name_S_filename)-len_of_last_part]
	//print out_put_path
end


function/S num2str_for_VP(variable input_variable,string format_string)
	string output=""
	sprintf output, format_string, input_variable

	return output
end


Function ButtonProc_convert_Evac_VP(ctrlName) : ButtonControl
	String ctrlName
	Nvar order_of_waves=root:Macro_VP:No_of_LEIPS_wave
	convert_Vbias_to_Evac_and_draw_graph(order_of_waves)
	put_cursor_for_LEIPS_fitting()
End


Function ButtonProc_forREELS_cursor(ctrlName) : ButtonControl
	String ctrlName
	put_cursor_for_REELS_fitting()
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
Function EFStep_KE(w, x) : FitFunc
	Wave w
	Variable x

	Variable sigma = abs(w[4])
	Variable bg = w[0] + w[1] * (x - w[3])
	Variable stepPart = 0.5 * w[2] * erfc((x - w[3]) / (sqrt(2) * sigma))

	return bg + stepPart
End

// For binding-energy axis:
// occupied side is higher BE than EF, so intensity rises at high BE.
Function EFStep_BE(w, x) : FitFunc
	Wave w
	Variable x

	Variable sigma = abs(w[4])
	Variable bg = w[0] + w[1] * (x - w[3])
	Variable stepPart = 0.5 * w[2] * erfc(-(x - w[3]) / (sqrt(2) * sigma))

	return bg + stepPart
End

// ------------------------------
// Fit EF using cursor A-B on KE axis
// ------------------------------
Function FitEF_KE_AB(name_savedata, name_of_coef, hv)
	String name_savedata
	String name_of_coef
	Variable hv

	Variable checkedP1,checkedP2
	if (VP_ValidateCursors("A","B",6,checkedP1,checkedP2)<0)
		Abort "EF fitting requires at least six finite points on the same source Y/X trace."
	endif
	DFREF data_folder

	String wavelist_in_current_graph = TraceNameList("", ";", 1)
	wavelist_in_current_graph = ReplaceString("'", wavelist_in_current_graph, "")

	Wave/Z Ywave = CsrWaveRef(A)
	Wave/Z YwaveB = CsrWaveRef(B)

	if (!WaveExists(Ywave) || !WaveExists(YwaveB))
		Abort "Cursor A and B must be placed on the graph."
	endif

	if (!WaveRefsEqual(Ywave, YwaveB))
		Abort "Cursor A and B must be placed on the same wave."
	endif

	data_folder = GetWavesDataFolderDFR(Ywave)

	Variable p1 = pcsr(A)
	Variable p2 = pcsr(B)

	if (p2 < p1)
		Variable ptmp = p1
		p1 = p2
		p2 = ptmp
	endif

	Variable flgX = 0
	if (WaveExists(CsrXWaveRef(A)))
		Wave Xwave = CsrXWaveRef(A)
		flgX = 1
	endif

	Variable x1, x2
	if (flgX)
		x1 = Xwave[p1]
		x2 = Xwave[p2]
	else
		x1 = pnt2x(Ywave, p1)
		x2 = pnt2x(Ywave, p2)
	endif

	Variable xMin = min(x1, x2)
	Variable xMax = max(x1, x2)

	WaveStats/Q/R=[p1, p2] Ywave
	Variable yMin = V_min
	Variable yMax = V_max

	Make/FREE/D/N=5 wave_coef

	wave_coef[0] = yMin
	wave_coef[1] = 0
	wave_coef[2] = yMax - yMin
	wave_coef[3] = (xMin + xMax) / 2
	wave_coef[4] = 0.10

	Variable V_fitError=0,V_fitQuitReason=0
	if (flgX)
		FuncFit/Q EFStep_KE wave_coef Ywave[p1, p2] /X=Xwave
	else
		FuncFit/Q EFStep_KE wave_coef Ywave[p1, p2]
	endif

	if (V_fitError || V_fitQuitReason || numtype(wave_coef[3]) || numtype(wave_coef[4]) || wave_coef[4]==0)
		Abort "EF fit failed; no EF result was published."
	endif

	Duplicate/O wave_coef,data_folder:$(name_of_coef)
	Note/K data_folder:$(name_of_coef),"VP_source="+GetWavesDataFolder(Ywave,2)+";VP_kind=FitEF_KE_AB;"
	Variable nFit = 400
	Make/D/O/N=(nFit) data_folder:$(name_savedata)
	Make/D/O/N=(nFit) data_folder:$(name_savedata + "_x")

	Wave wave_fit = data_folder:$(name_savedata)
	Wave wave_fit_x = data_folder:$(name_savedata + "_x")

	wave_fit_x = xMin + p * (xMax - xMin) / (nFit - 1)
	wave_fit = EFStep_KE(wave_coef, wave_fit_x[p])

	if (FindListItem(NameOfWave(wave_fit), wavelist_in_current_graph) == -1)
		AppendToGraph wave_fit vs wave_fit_x
		ModifyGraph rgb($(NameOfWave(wave_fit)))=(1,16019,65535)
	endif

	Variable EFpos = wave_coef[3]
	Variable sigma = abs(wave_coef[4])
	Variable fwhm = 2.35482 * sigma
	Variable phiAnalyzer = hv - EFpos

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
Function FitEF_BE_AB(name_savedata, name_of_coef)
	String name_savedata
	String name_of_coef

	Variable checkedP1,checkedP2
	if (VP_ValidateCursors("A","B",6,checkedP1,checkedP2)<0)
		Abort "EF fitting requires at least six finite points on the same source Y/X trace."
	endif
	DFREF data_folder

	String wavelist_in_current_graph = TraceNameList("", ";", 1)
	wavelist_in_current_graph = ReplaceString("'", wavelist_in_current_graph, "")

	Wave/Z Ywave = CsrWaveRef(A)
	Wave/Z YwaveB = CsrWaveRef(B)

	if (!WaveExists(Ywave) || !WaveExists(YwaveB))
		Abort "Cursor A and B must be placed on the graph."
	endif

	if (!WaveRefsEqual(Ywave, YwaveB))
		Abort "Cursor A and B must be placed on the same wave."
	endif

	data_folder = GetWavesDataFolderDFR(Ywave)

	Variable p1 = pcsr(A)
	Variable p2 = pcsr(B)

	if (p2 < p1)
		Variable ptmp = p1
		p1 = p2
		p2 = ptmp
	endif

	Variable flgX = 0
	if (WaveExists(CsrXWaveRef(A)))
		Wave Xwave = CsrXWaveRef(A)
		flgX = 1
	endif

	Variable x1, x2
	if (flgX)
		x1 = Xwave[p1]
		x2 = Xwave[p2]
	else
		x1 = pnt2x(Ywave, p1)
		x2 = pnt2x(Ywave, p2)
	endif

	Variable xMin = min(x1, x2)
	Variable xMax = max(x1, x2)

	WaveStats/Q/R=[p1, p2] Ywave
	Variable yMin = V_min
	Variable yMax = V_max

	Make/FREE/D/N=5 wave_coef

	wave_coef[0] = yMin
	wave_coef[1] = 0
	wave_coef[2] = yMax - yMin
	wave_coef[3] = (xMin + xMax) / 2
	wave_coef[4] = 0.10

	Variable V_fitError=0,V_fitQuitReason=0
	if (flgX)
		FuncFit/Q EFStep_BE wave_coef Ywave[p1, p2] /X=Xwave
	else
		FuncFit/Q EFStep_BE wave_coef Ywave[p1, p2]
	endif

	if (V_fitError || V_fitQuitReason || numtype(wave_coef[3]) || numtype(wave_coef[4]) || wave_coef[4]==0)
		Abort "EF fit failed; no EF result was published."
	endif

	Duplicate/O wave_coef,data_folder:$(name_of_coef)
	Note/K data_folder:$(name_of_coef),"VP_source="+GetWavesDataFolder(Ywave,2)+";VP_kind=FitEF_BE_AB;"
	Variable nFit = 400
	Make/D/O/N=(nFit) data_folder:$(name_savedata)
	Make/D/O/N=(nFit) data_folder:$(name_savedata + "_x")

	Wave wave_fit = data_folder:$(name_savedata)
	Wave wave_fit_x = data_folder:$(name_savedata + "_x")

	wave_fit_x = xMin + p * (xMax - xMin) / (nFit - 1)
	wave_fit = EFStep_BE(wave_coef, wave_fit_x[p])

	if (FindListItem(NameOfWave(wave_fit), wavelist_in_current_graph) == -1)
		AppendToGraph wave_fit vs wave_fit_x
		ModifyGraph rgb($(NameOfWave(wave_fit)))=(1,16019,65535)
	endif

	Variable EFpos = wave_coef[3]
	Variable sigma = abs(wave_coef[4])
	Variable fwhm = 2.35482 * sigma

	Print "===== EF fit result, cursor A-B, BE axis ====="
	Print "EF position = ", EFpos, " eV"
	Print "Gaussian sigma = ", sigma, " eV"
	Print "Gaussian FWHM = ", fwhm, " eV"
	Print "Expected EF position on BE axis: 0 eV"

	return 1
End

Function ButtonProc_FitEF_KE_AB(ctrlName) : ButtonControl
	String ctrlName

	Wave/Z Ywave = CsrWaveRef(A)
	if (!WaveExists(Ywave))
		Abort "Cursor A must be placed on the target wave."
	endif

	String baseName = NameOfWave(Ywave)
	FitEF_KE_AB(baseName + "_EF_fit_KE", "coef_EF_KE", 1486.6)
End


Function ButtonProc_FitEF_BE_AB(ctrlName) : ButtonControl
	String ctrlName

	Wave/Z Ywave = CsrWaveRef(A)
	if (!WaveExists(Ywave))
		Abort "Cursor A must be placed on the target wave."
	endif

	String baseName = NameOfWave(Ywave)
	FitEF_BE_AB(baseName + "_EF_fit_BE", "coef_EF_BE")
End
// v8.3.9 safety helpers. One experiment remains one shared analysis.
Function VP_InitAnalysis()
	NewDataFolder/O root:Macro_VP
	NewDataFolder/O root:Macro_VP:UPS_analysis
	// Detect legacy state before creating defaults; never reset an existing experiment.
	NVAR/Z oldVBM=root:Macro_VP:VBM_UPS
	NVAR/Z oldCut=root:Macro_VP:Ecutoff_UPS
	Variable legacy=NVAR_Exists(oldVBM) && NVAR_Exists(oldCut)
	String names="plotn;type_bandpass_filter;Evac_LEET_der;No_of_LEIPS_wave;EF_minus_EVBM_UPSLEIPS;IP_UPS;EA_LEIPS;VBM_UPS;Ecutoff_UPS;IP_UPSLEIPS;EA_UPSLEIPS;Eg_REELS"
	Variable i
	for (i=0;i<ItemsInList(names);i+=1)
		NVAR/Z value=$("root:Macro_VP:"+StringFromList(i,names))
		if (!NVAR_Exists(value))
			Variable/G $("root:Macro_VP:"+StringFromList(i,names))=0
		endif
	endfor
	NVAR bandpass=root:Macro_VP:type_bandpass_filter, order=root:Macro_VP:No_of_LEIPS_wave
	if (!legacy)
		bandpass=1
		order=2
		Variable/G root:Macro_VP:VP_state_version=1
		Variable/G root:Macro_VP:VP_VBM_valid=0
		Variable/G root:Macro_VP:VP_Ecut_valid=0
	endif
	SVAR/Z xl=root:Macro_VP:Xlist, yl=root:Macro_VP:Ylist, sample=root:Macro_VP:UPS_analysis:sample_name
	if (!SVAR_Exists(xl))
		String/G root:Macro_VP:Xlist=""
	endif
	if (!SVAR_Exists(yl))
		String/G root:Macro_VP:Ylist=""
	endif
	if (!SVAR_Exists(sample))
		String/G root:Macro_VP:UPS_analysis:sample_name="Li\B10\MGeP\B2\MS\B12\M"
	endif
	if (!WaveExists(root:Macro_VP:W_coef_Epeak_LEET_der))
		Make/D/N=4 root:Macro_VP:W_coef_Epeak_LEET_der=NaN
	endif
End

Function VP_IPReady()
	NVAR/Z state=root:Macro_VP:VP_state_version
	NVAR/Z vbm=root:Macro_VP:VBM_UPS, cutoff=root:Macro_VP:Ecutoff_UPS
	if (!NVAR_Exists(vbm) || !NVAR_Exists(cutoff))
		return 0
	endif
	if (numtype(vbm) || numtype(cutoff))
		return 0
	endif
	if (!NVAR_Exists(state))
		return 1 // legacy shared globals are deliberately accepted
	endif
	NVAR/Z vbmValid=root:Macro_VP:VP_VBM_valid, cutValid=root:Macro_VP:VP_Ecut_valid
	if (!NVAR_Exists(vbmValid) || !NVAR_Exists(cutValid))
		return 0
	endif
	return vbmValid==1 && cutValid==1
End

Function VP_RecordResult(source,kind)
	Wave source
	Variable kind
	// A first recomputation in a legacy experiment retains the other existing result.
	NVAR/Z state=root:Macro_VP:VP_state_version
	if (!NVAR_Exists(state))
		Variable/G root:Macro_VP:VP_state_version=1
		Variable/G root:Macro_VP:VP_VBM_valid=1
		Variable/G root:Macro_VP:VP_Ecut_valid=1
	endif
	if (kind==1)
		Variable/G root:Macro_VP:VP_VBM_valid=1
		String/G root:Macro_VP:VP_VBM_source=GetWavesDataFolder(source,2)
	else
		Variable/G root:Macro_VP:VP_Ecut_valid=1
		String/G root:Macro_VP:VP_Ecut_source=GetWavesDataFolder(source,2)
	endif
End

Function VP_InitTables()
	NewDataFolder/O root:Macro_VP
	NewDataFolder/O root:Macro_VP:UPS_analysis
	if (!WaveExists(root:Macro_VP:UPS_analysis:Voltage_UPS_wave))
		Make/D/N=4 root:Macro_VP:UPS_analysis:Voltage_UPS_wave={-10,-7,-5,0}
	endif
	if (!WaveExists(root:Macro_VP:UPS_analysis:Voltage_for_IP_UPS_wave))
		Make/D/N=3 root:Macro_VP:UPS_analysis:Voltage_for_IP_UPS_wave={-10,-7,-5}
	endif
	String names="EVBM_UPS_wave;Ecutoff_UPS_wave;IP_UPS_wave"
	Variable i,n
	for (i=0;i<3;i+=1)
		String path="root:Macro_VP:UPS_analysis:"+StringFromList(i,names)
		if (!WaveExists($path))
			n=SelectNumber(i==0,3,4)
			Make/D/N=(n) $path=NaN
		endif
	endfor
End

// Parse all regions before the caller creates any published numeric waves.
// Five nonempty header rows; row 3 contains the original region name.
Function VP_ParseBlocks(rows,outX,outY,regions,starts,counts)
	Wave/T rows,regions
	Wave outX,outY,starts,counts
	Redimension/N=0 outX,outY,regions,starts,counts
	Variable i=0,first,last,n,j,x,y,offset=0,block=0,matched
	String line
	for (;i<numpnts(rows);)
		if (strlen(TrimString(rows[i]))==0)
			i+=1
			continue
		endif
		first=i
		for (;i<numpnts(rows);i+=1)
			if (strlen(TrimString(rows[i]))==0)
				break
			endif
		endfor
		last=i
		n=last-first-5
		if (n<2 || strlen(TrimString(rows[first+2]))==0)
			return -1
		endif
		// A full finite X,Y pair is a data row, never one of the five headers.
		// Numeric scalars and labelled instrument metadata remain valid headers.
		for (j=first;j<first+5;j+=1)
			line=TrimString(rows[j])
			if (ItemsInList(line,",")!=2)
				continue
			endif
			if (VP_NumberField(StringFromList(0,line,",")) && VP_NumberField(StringFromList(1,line,",")))
				x=NaN; y=NaN
				sscanf line,"%f , %f",x,y
				if (V_flag==2 && numtype(x)==0 && numtype(y)==0)
					return -1
				endif
			endif
		endfor
		Redimension/N=(offset+n) outX,outY
		for (j=0;j<n;j+=1)
			line=TrimString(rows[first+5+j])
			if (ItemsInList(line,",")!=2)
				return -1
			endif
			// sscanf must consume both finite numbers. Strict numeric fields reject trailing garbage.
			if (!VP_NumberField(StringFromList(0,line,",")) || !VP_NumberField(StringFromList(1,line,",")))
				return -1
			endif
			x=NaN; y=NaN
			sscanf line,"%f,%f",x,y
			matched=V_flag
			if (matched!=2 || numtype(x) || numtype(y))
				return -1
			endif
			outX[offset+j]=x
			outY[offset+j]=y
		endfor
		Redimension/N=(block+1) regions,starts,counts
		regions[block]=rows[first+2]
		starts[block]=offset
		counts[block]=n
		offset+=n
		block+=1
	endfor
	return SelectNumber(block>0,-1,0)
End

Function VP_NumberField(field)
	String field
	field=TrimString(field)
	return GrepString(field,"^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)([eE][+-]?[0-9]+)?$")
End

Function VP_ImportBlocks(rows,prefix,derivative,showGraphs)
	Wave/T rows
	String prefix
	Variable derivative,showGraphs
	Make/FREE/D/N=0 xx,yy,starts,counts
	Make/FREE/T/N=0 regions
	if (VP_ParseBlocks(rows,xx,yy,regions,starts,counts)<0)
		return -1
	endif
	SVAR/Z xl=root:Macro_VP:Xlist, yl=root:Macro_VP:Ylist
	Variable i,n,first
	String element,xname,yname
	Struct Rect position
	for (i=0;i<numpnts(regions);i+=1)
		element=regions[i]
		if (derivative==1)
			element+="_der"
		endif
		xname=VP_UniqueWaveName(prefix+"_"+element+"_BE")
		Make/D/N=(counts[i]) $xname
		Wave xwave=$xname
		yname=VP_UniqueWaveName(prefix+"_"+element+"_CPS")
		Make/D/N=(counts[i]) $yname
		Wave ywave=$yname
		first=starts[i]
		xwave=xx[first+p]
		ywave=yy[first+p]
		if (SVAR_Exists(xl) && SVAR_Exists(yl))
			xl=AddListItem(GetWavesDataFolder(xwave,2),xl,";",Inf)
			yl=AddListItem(GetWavesDataFolder(ywave,2),yl,";",Inf)
		endif
		if (showGraphs)
			calc_graph_position(position)
			Display/W=(position.left,position.top,position.right,position.bottom) ywave vs xwave
			if (derivative<0)
				graphstyle_VP()
			else
				graph_style_LEET_VP()
			endif
			TextBox/C/N=text0/F=0/A=LC/X=3/Y=40 "\f01"+element
		endif
	endfor
	return 0
End

// The returned paths, not reconstructed header labels, are the import's X/Y mapping.
Function VP_ValidateCasa(rows,first,cols)
	Wave/T rows
	Variable &first,&cols
	Variable i,j,n=numpnts(rows)-8
	String header,field
	first=-1
	if (n<2)
		return -1
	endif
	header=rows[7]
	cols=ItemsInList(header,",")
	for (i=0;i<cols;i+=1)
		field=ReplaceString("\"",TrimString(StringFromList(i,header,",")),"")
		field=ReplaceString(" ",field,"")
		if (cmpstr(field,"B.E.")==0)
			first=i
			break
		endif
	endfor
	if (first<0 || first>=cols-1)
		return -1
	endif
	// Complete numeric validation happens before any published wave creation.
	for (j=8;j<numpnts(rows);j+=1)
		if (ItemsInList(rows[j],",")!=cols)
			return -1
		endif
		for (i=first;i<cols;i+=1)
			field=StringFromList(i,rows[j],",")
			if (!VP_NumberField(field) || numtype(str2num(field)))
				return -1
			endif
		endfor
	endfor
	return 0
End

Function VP_ImportCasa(rows,prefix,names)
	Wave/T rows
	String prefix,&names
	Variable i,first,cols,n=numpnts(rows)-8
	String header="",field,base,path
	names=""
	if (VP_ValidateCasa(rows,first,cols)<0)
		return -1
	endif
	header=rows[7]
	for (i=first;i<cols;i+=1)
		field=ReplaceString("\"",StringFromList(i,header,","),"")
		field=ReplaceString(" ",field,"")
		field=ReplaceString(".",field,"")
		base=CleanupName(prefix+"_"+field,0)
		path=VP_UniqueWaveName(base)
		Make/D/N=(n) $path
		Wave output=$path
		output=str2num(StringFromList(i,rows[p+8],","))
		names=AddListItem(GetWavesDataFolder(output,2),names,";",Inf)
	endfor
	return 0
End

Function VP_ClampPoint(index,n)
	Variable index,n
	return max(0,min(n-1,round(index)))
End

Function VP_PeakIndex(ywave)
	Wave ywave
	Variable i,best=-1,value=-Inf
	for (i=0;i<numpnts(ywave);i+=1)
		if (numtype(ywave[i])==0 && ywave[i]>value)
			best=i
			value=ywave[i]
		endif
	endfor
	return best
End

Function VP_ValidateCursors(first,second,minimum,p1,p2)
	String first,second
	Variable minimum,&p1,&p2
	Wave/Z ya=CsrWaveRef($first), yb=CsrWaveRef($second)
	Wave/Z xa=CsrXWaveRef($first), xb=CsrXWaveRef($second)
	if (!WaveExists(ya) || !WaveExists(yb))
		return -1
	endif
	if (!WaveRefsEqual(ya,yb) || cmpstr(CsrInfo($first),"")==0 || cmpstr(CsrInfo($second),"")==0)
		return -1
	endif
	if (WaveExists(xa)!=WaveExists(xb))
		return -1
	endif
	if (WaveExists(xa))
		if (!WaveRefsEqual(xa,xb))
			return -1
		endif
	endif
	// Identical Y waves may occur as multiple traces; require identical trace too.
	if (cmpstr(StringByKey("TNAME",CsrInfo($first)),StringByKey("TNAME",CsrInfo($second)))!=0)
		return -1
	endif
	if (NumberByKey("ISFREE",CsrInfo($first)) || NumberByKey("ISFREE",CsrInfo($second)))
		return -1
	endif
	p1=min(pcsr($first),pcsr($second))
	p2=max(pcsr($first),pcsr($second))
	if (p1<0 || p2>=numpnts(ya) || p2-p1+1<minimum)
		return -1
	endif
	Variable i,x,xmin=Inf,xmax=-Inf
	for (i=p1;i<=p2;i+=1)
		x=pnt2x(ya,i)
		if (WaveExists(xa))
			if (i>=numpnts(xa))
				return -1
			endif
			x=xa[i]
		endif
		if (numtype(ya[i]) || numtype(x))
			return -1
		endif
		xmin=min(xmin,x)
		xmax=max(xmax,x)
	endfor
	if (minimum>1 && xmax<=xmin)
		return -1
	endif
	return 0
End

Function VP_StoreLine(source,coefficients,kind,[sourceX])
	Wave source,coefficients
	Variable kind
	Wave/Z sourceX
	DFREF folder=GetWavesDataFolderDFR(source)
	String suffix=SelectString(kind==3 || kind==4,"VBM","Ecut")
	String role=SelectString(kind==1 || kind==3,"BG","edge")
	String name="coef_"+role+"_"+suffix
	Duplicate/O coefficients,folder:$name
	Wave stored=folder:$name
	String xpath="scaled:"+num2str(DimOffset(source,0))+":"+num2str(DimDelta(source,0))
	if (!ParamIsDefault(sourceX) && WaveExists(sourceX))
		xpath=GetWavesDataFolder(sourceX,2)
	endif
	Note/K stored,"VP_source="+GetWavesDataFolder(source,2)+";VP_kind="+num2str(kind)+";VP_xsource="+xpath+";"
	// Compatibility aliases are the last successful result, never calculation fallback.
	Duplicate/O stored,folder:$("coef_"+role)
End

Function VP_CoefMatches(coefficients,source,kind)
	Wave/Z coefficients,source
	Variable kind
	if (!WaveExists(coefficients) || !WaveExists(source))
		return 0
	endif
	if (numpnts(coefficients)!=2)
		return 0
	endif
	Variable actualKind=NumberByKey("VP_kind",note(coefficients),"=",";")
	// A constant REELS background is a VBM background, but retains its original kind.
	return cmpstr(StringByKey("VP_source",note(coefficients),"=",";"),GetWavesDataFolder(source,2))==0 && (actualKind==kind || (kind==2 && actualKind==5))
End

Function/WAVE VP_ResultSource(kind)
	Variable kind
	String first=SelectString(kind==2,"A","E"), second=SelectString(kind==2,"C","G")
	Variable edgeKind=SelectNumber(kind==2,1,3), bgKind=SelectNumber(kind==2,2,4)
	Wave/Z cursorSource=CsrWaveRef($first)
	if (!WaveExists(cursorSource))
		Wave/Z cursorSource=CsrWaveRef($second)
	endif
	if (WaveExists(cursorSource))
		return cursorSource
	endif
	// Without a cursor accept only one unambiguous source with matching fit provenance.
	String traces=TraceNameList("",";",1),suffix=SelectString(kind==2,"VBM","Ecut")
	Wave/Z selected=$""
	Variable i
	for (i=0;i<ItemsInList(traces);i+=1)
		Wave/Z candidate=TraceNameToWaveRef("",StringFromList(i,traces))
		if (!WaveExists(candidate) || strlen(StringByKey("VP_source",note(candidate),"=",";")))
			continue
		endif
		DFREF folder=GetWavesDataFolderDFR(candidate)
		Wave/Z edge=folder:$("coef_edge_"+suffix), bg=folder:$("coef_BG_"+suffix)
		if (VP_CoefMatches(edge,candidate,edgeKind) && VP_CoefMatches(bg,candidate,bgKind))
			if (WaveExists(selected) && !WaveRefsEqual(selected,candidate))
				return $""
			endif
			Wave selected=candidate
		endif
	endfor
	return selected
End

Function VP_Intersection(edge,bg)
	Wave/Z edge,bg
	if (!WaveExists(edge) || !WaveExists(bg))
		return NaN
	endif
	if (numpnts(edge)!=2 || numpnts(bg)!=2)
		return NaN
	endif
	if (numtype(edge[0]) || numtype(edge[1]) || numtype(bg[0]) || numtype(bg[1]))
		return NaN
	endif
	Variable denominator=bg[1]-edge[1]
	if (abs(denominator)<=1e-12*max(1,max(abs(bg[1]),abs(edge[1]))))
		return NaN
	endif
	Variable result=(edge[0]-bg[0])/denominator
	if (numtype(result))
		return NaN
	endif
	return result
End

Function VP_FinitePairs(sourceY,sourceX,outY,outX)
	Wave sourceY,sourceX,outY,outX
	Variable i,n=0
	Redimension/N=0 outY,outX
	for (i=0;i<min(numpnts(sourceY),numpnts(sourceX));i+=1)
		if (numtype(sourceY[i]) || numtype(sourceX[i]))
			continue
		endif
		Redimension/N=(n+1) outY,outX
		outY[n]=sourceY[i]
		outX[n]=sourceX[i]
		n+=1
	endfor
	return n
End

Function VP_PlaceCursor(cursorName,traceIndex,index)
	String cursorName
	Variable traceIndex,index
	String trace=StringFromList(traceIndex,TraceNameList("",";",5))
	Wave/Z source=TraceNameToWaveRef("",trace)
	if (!WaveExists(source) || numpnts(source)<1)
		return -1
	endif
	Cursor/P $cursorName,$trace,VP_ClampPoint(index,numpnts(source))
	return 0
End

Function/S VP_UniqueWaveName(base)
	String base
	base=CleanupName(base,0)
	if (CheckName(base,1)==0)
		return base
	endif
	return UniqueName(base,1,0)
End

Function VP_ValidateCasaRegions(rows,bounds)
	Wave/T rows
	Wave bounds
	Variable region,first,cols
	if (numpnts(bounds)<2)
		return -1
	endif
	for (region=0;region<numpnts(bounds)-1;region+=1)
		if (numtype(bounds[region]) || numtype(bounds[region+1]))
			return -1
		endif
		if (bounds[region]<0 || bounds[region+1]>numpnts(rows) || bounds[region+1]-bounds[region]<10)
			return -1
		endif
		Duplicate/FREE/RMD=[bounds[region],bounds[region+1]-1] rows,block
		if (VP_ValidateCasa(block,first,cols)<0)
			return -1
		endif
	endfor
	return 0
End

// Reserve the fit suffix and numeric uniqueness suffix within Igor8's 255-byte limit.
// Only a matching fit output may be reused; a measured source is never a destination.
Function/S VP_FitCurveName(source,suffix,kind)
	Wave source
	String suffix
	Variable kind
	DFREF previous=GetDataFolderDFR()
	DFREF folder=GetWavesDataFolderDFR(source)
	SetDataFolder folder
	String base=CleanupName(NameOfWave(source),0)
	Variable prefixBytes=max(1,240-strlen(suffix))
	base=base[0,min(strlen(base),prefixBytes)-1]+suffix
	Wave/Z candidate=$base
	Variable reusable=0
	if (WaveExists(candidate))
		if (!WaveRefsEqual(candidate,source))
			String provenance=note(candidate)
			String sourcePath=StringByKey("VP_source",provenance,"=",";")
			Wave/Z recordedSource=$sourcePath
			if (WaveExists(recordedSource))
				reusable=WaveRefsEqual(recordedSource,source) && cmpstr(sourcePath,GetWavesDataFolder(source,2))==0 && cmpstr(StringByKey("VP_output",provenance,"=",";"),"fit_curve")==0 && NumberByKey("VP_curve_kind",provenance,"=",";")==kind
			endif
		endif
	endif
	if (!reusable && CheckName(base,1)!=0)
		base=UniqueName(base,1,0)
	endif
	SetDataFolder previous
	return base
End
