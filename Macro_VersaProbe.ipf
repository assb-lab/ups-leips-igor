#pragma TextEncoding = "UTF-8"
#pragma rtGlobals=3		// Use modern global access method and strict wave access.

// Macro versa Probe v8.3.8
// Requirements: IgorPro64 v8.0

Menu  "Macros"
	submenu "Macro_VersaProbe_v8_3_8"
		"XPSload_VP,load XPS data (csv) outputted by Multipak ",XPSload_VP()
		"XPSsave_VP(),Save txt data for CasaXPS",XPSsave_VP()
		"Casaload_All(),load XPS data (csv) outputted by CasaXPS ", Casaload_All()
		"UPS_analysis", UPS_analysis_new()
		"Copytraces2(), Copytraces: 2nd active to active graph/SV",Copytraces2()
		"Copytraces_oft(), Copytraces_with_ofset",Copytraces_oft()
		"intitCP_VP(),Initialize_ofset: ofsetvalue,increment(recommend=1),",intitCP_VP(oftCP1,intCP1)
		"Fit EF from cursor A and B",ButtonProc_FitEF_BE_AB("")
		"Execute_Clipboard /Sc", ec()
		
	end
end

macro UPS_analysis_new()
	Newdatafolder/O/S root:Macro_VP
	Newdatafolder/O UPS_analysis
	Make/D/O/N=4 root:Macro_VP:W_coef_Epeak_LEET_der
	variable/G plotn
	string/G Xlist
	string/G Ylist
	string/G :UPS_analysis:sample_name="Li\B10\MGeP\B2\MS\B12\M"
	variable/G type_bandpass_filter=1
	variable/G Evac_LEET_der=0
	variable/G No_of_LEIPS_wave=2
	variable/G EF_minus_EVBM_UPSLEIPS=0
	variable/G IP_UPS=0
	variable/G EA_LEIPS=0
	variable/G VBM_UPS=0
	variable/G Ecutoff_UPS=0
	variable/G IP_UPSLEIPS=0
	variable/G EA_UPSLEIPS=0
	variable/G Eg_REELS=0
	
	UPS_analysis()
	setdataFolder root:
end

macro ec()

	string ab=GetScrapText()
	Execute/P ab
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
	
	NewdataFolder/O/S $(Filename)	
	LoadWave/A/Q/J/K=2/V={"","\t,",0,0}/B=columnInfoStr Filepath
	print "output "+Filename
	 
	wave/T Fname=$(Filename)
	int i=0,j=0,k=0,l=0
	int numofw=numpnts(Fname)
	
	make/N=(numofw) Pointsplit
	
	for(i=0; i<numofw; i+=1)
	
		if(cmpstr(Fname[i],"")==0)
			Pointsplit[j]=i
			j +=1
		Endif
	endfor
	
	Redimension/N=(j) Pointsplit
	
	insertpoints 0,1, Pointsplit
	Pointsplit[0]=-1
	
	int numofw2=0
	
	string wav0="buf",wav1="",wav2="",wav3="",element=""
	variable x1,y1
	
	Struct Rect graph_pos		
	
	for(i=0; i<j; i+=1)
		calc_graph_position(graph_pos)
		wav1 = wav0 +num2str(i)
		Duplicate/RMD=[Pointsplit[i]+1, Pointsplit[i+1]-1] Fname, $(wav1)
		numofw=numpnts($(wav1))-5
		element=Fname[Pointsplit[i]+3]
		wav2=Filename+"_"+element+"_BE"
		wav3=Filename+"_"+element+"_CPS"
		make/N=(numofw) $(wav2)
		make/N=(numofw) $(wav3)
		wave/T wnam=$(wav1)
		wave Wavb1=$(wav2)
		wave Wavb2=$(wav3)
		for(k=0; k<numofw; k+=1)
			sscanf wnam[k+5], "%f,%f", x1,y1
			if(x1==0 && y1==0)
				deletepoints k, numofw-k,Wavb1
				deletepoints k, numofw-k,Wavb2
				break				
			Endif
			Wavb1[k]=x1
			Wavb2[k]=y1
				
		Endfor		
		killwaves $(wav1)
		xl=AddListItem(GetWavesDataFolder(Wavb1,2),xl,";",ItemsInList(xl))
		yl=AddListItem(GetWavesDataFolder(Wavb2,2),yl,";",ItemsInList(yl))

			
		Display /W=(graph_pos.left,graph_pos.top,graph_pos.right,graph_pos.bottom) Wavb2 vs Wavb1
		graphstyle_VP()
		TextBox/C/N=text0/F=0/A=LC/X=3.00/Y=40.00 "\f01"+element
		waveclear wnam ,Wavb1,Wavb2

	Endfor
	killwaves Pointsplit, $(Filename)
	waveclear Fname	
	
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
	
	NewdataFolder/O/S $(Filename)	
	LoadWave/A/Q/J/K=2/V={"","\t,",0,0}/B=columnInfoStr Filepath
	
	
	WAVE/T dataw=$(Filename)
	int wavst=whichListItem("B.E.", dataw[7] ,",")
	int wavlst=ItemsInList(dataw[7],",")
	int datalst=numpnts(dataw)
	
	string wavname=""
		
	dataw[7] =replacestring(" ",dataw[7],"")
	dataw[7] =replacestring("\"",dataw[7],"")
	dataw[7] =replacestring(".",dataw[7],"")
	
	int i,j,k=1
	for(i=wavst;i<wavlst;i++)
		
		wavname= Filename+"_"+StringFromList(i,dataw[7],",")
		if(waveExists($(wavname)))
			dataw[7]=removelistitem(i+1,AddListItem(StringFromList(i,dataw[7],",")+num2str(k),dataw[7],",",i),",")
			wavname= Filename+"_"+StringFromList(i,dataw[7],",")
			k+=1
		Endif
		make/O/N=(datalst-8) $(wavname)
		wave  wavbuf= $(wavname)
		
		for(j=0;j<datalst-8;j++)
			wavbuf[j]=str2num(StringFromList(i,dataw[j+8],","))
			
		Endfor
		waveclear wavbuf
				
	Endfor

	Struct Rect graph_pos		
	calc_graph_position(graph_pos)	

	string wavnam0
	Display /W=(graph_pos.left,graph_pos.top,graph_pos.right,graph_pos.bottom)
	
	for(i=wavst+1;i<wavlst;i++)
		wavname= Filename+"_"+StringFromList(i,dataw[7],",")
		wavnam0= Filename+"_"+StringFromList(wavst,dataw[7],",")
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
	columnInfoStr +="N="+Filename+";"
	
	LoadWave/A/Q/J/K=2/V={"","\t,",0,0}/B=columnInfoStr Filepath
	
	wave/T wl=$(Filename)
	
	print "load file is "+Filepath
	
	grep/Q/E="Characteristic"/INDX wl 
	wave tes=W_index
	
	tes -=1
	
	variable elenum=numpnts(tes)
	print "The number of region is "+num2str(elenum)
	insertpoints elenum, 1, tes
	tes[elenum]=numpnts(wl)
	
	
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
	print "The names of regions are as follows: "
	print xl
	
	string wavbuf=""
	NewdataFolder/O $(Filename)	
	for(i=0;i<elenum;i++)
		
		wavbuf=(Filename)+"_"+num2str(i+1)+"_"+StringFromList(i,xl,";")
		Duplicate/RMD=[tes[i], tes[i+1]-1] wl, $(wavbuf)
		Casaload_All2(wavbuf,Filename)
		killwaves $(wavbuf)
	endfor
	killwaves $(Filename),tes
	waveclear wl,tes
	
end

function Casaload_All2(wavnam,fn)
	string wavnam
	string fn	

	setdataFolder root:
	
	WAVE/T dataw=$(wavnam)
	NewdataFolder/O/S $("root:"+fn+":'"+wavnam+"'")	
		
	int wavst=whichListItem("B.E.", dataw[7] ,",")
	int wavlst=ItemsInList(dataw[7],",")
	int datalst=numpnts(dataw)
	
	string wavname=""
	
		
	dataw[7] =replacestring(" ",dataw[7],"")
	dataw[7] =replacestring("\"",dataw[7],"")
	dataw[7] =replacestring(".",dataw[7],"")	
	
	int i,j,k=1
	for(i=wavst;i<wavlst;i++)
		
		wavname= wavnam+"_"+StringFromList(i,dataw[7],",")
		if(waveExists($(wavname)))
			dataw[7]=removelistitem(i+1,AddListItem(StringFromList(i,dataw[7],",")+num2str(k),dataw[7],",",i),",")
			wavname= wavnam+"_"+StringFromList(i,dataw[7],",")
			k+=1
		Endif
		make/O/N=(datalst-8) $(wavname)
		wave  wavbuf= $(wavname)
		
		for(j=0;j<datalst-8;j++)
			wavbuf[j]=str2num(StringFromList(i,dataw[j+8],","))
			
		Endfor
		waveclear wavbuf
				
	Endfor
		
	Struct Rect graph_pos		
	calc_graph_position(graph_pos)
			
	string wavnam0
	Display /W=(graph_pos.left,graph_pos.top,graph_pos.right,graph_pos.bottom)
	
	WAVE Clrwav=	root:Macro_VP:ColorforXPS
	variable l=0
	
	for(i=wavst+1;i<wavlst;i++)
		wavname= wavnam+"_"+StringFromList(i,dataw[7],",")
		wavnam0= wavnam+"_"+StringFromList(wavst,dataw[7],",")
		appendtograph $(wavname) vs $(wavnam0)
		l=mod((i-wavst-1),13)
		ModifyGraph rgb[i-wavst-1]=(Clrwav[l][0],Clrwav[l][1],Clrwav[l][2]),mode[i-wavst-1]=7,hbFill[i-wavst-1]=2,toMode[i-wavst-1]=1
		
	endfor	

	graphstyle_VP()
	
	ModifyGraph mode[0]=3,marker[0]=8,opaque[0]=1,msize[0]=2,rgb[0]=(0,0,0),mrkThick[0]=0.5
	ModifyGraph rgb[wavlst-2-wavst-1]=(34952,34952,34952), mode[wavlst-2-wavst-1]=0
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

	string name_savedata
	string name_of_coef
	variable typ
	variable flg=0
	string name_of_cursor=""
	
	DFREF data_folder 	
	
	string wavelist_in_current_graph = traceNameList("",";",1)
	wavelist_in_current_graph = replacestring( "'",wavelist_in_current_graph,"")
		
	switch(typ)	// numeric switch
		case 1:	// execute if case matches expression
			name_of_cursor="A;B"
		
			break		// exit from switch
		case 2:
			name_of_cursor="C;D"
		
			break
		case 3:
			name_of_cursor="E;F"
			break
		case 4:
			name_of_cursor="G;H"
			break				
	
		case 5:
			name_of_cursor="C"	
			data_folder= GetWavesDataFolderDFR(csrWaveRef($(StringFromList(0,name_of_cursor))))
			Make/D/O/N=2 data_folder:$(name_of_coef)
			wave wave_coef =  data_folder:$(name_of_coef)
		
			variable Y_vaule = vcsr($(name_of_cursor))
		
			GetAxis/Q bottom
			variable X_min=V_min, X_max=V_max
		
		
			Make/D/O/N=2 data_folder:$(name_savedata)
		
		
			wave wave_fit =  data_folder:$(name_savedata)
			wave_fit =Y_vaule
			SetScale/P x X_min,X_max-X_min,"", wave_fit
		
			wave_coef[0] =Y_vaule
			wave_coef[1] =0
		
			if(FindListItem(nameofWave(wave_fit), wavelist_in_current_graph)== -1)
				appendtograph wave_fit  
				ModifyGraph rgb($(name_savedata))=(1,16019,65535)
			endif
				
			return		1
			break
	endswitch	
	
	data_folder= GetWavesDataFolderDFR(csrWaveRef($(StringFromList(0,name_of_cursor))))
	wave Ywave = csrWaveRef($(StringFromList(0,name_of_cursor)))
	
	if(WaveExists(csrxWaveRef($(StringFromList(0,name_of_cursor)))) ==1)
		wave Xwave =csrxWaveRef($(StringFromList(0,name_of_cursor)))
		flg=1
	else
		flg=0
	endif	

	Make/D/O/N=2 data_folder:$(name_of_coef)
	wave wave_coef_new = data_folder:$(name_of_coef)
	
	GetAxis/Q bottom
	variable x_graph_min=V_min, x_graph_max=V_max
	
	GetAxis/Q left
	variable y_graph_min=V_min, y_graph_max=V_max
	
	
	if(flg==1)
		CurveFit/W=0 line ,kwCWave=data_folder:$(name_of_coef) Ywave[pcsr($(StringFromList(0,name_of_cursor))),pcsr($(StringFromList(1,name_of_cursor)))] /X=Xwave 
	else 
		CurveFit/W=0 line ,kwCWave=data_folder:$(name_of_coef) Ywave[pcsr($(StringFromList(0,name_of_cursor))),pcsr($(StringFromList(1,name_of_cursor)))]  
	endif
	
	
	make/O/N=2,data_folder:$(name_savedata)
	wave wave_fit_new = data_folder:$(name_savedata)
	
	
	variable y_graph_x_min_fit = wave_coef_new[0]+wave_coef_new[1]*x_graph_min
	variable y_graph_x_max_fit = wave_coef_new[0]+wave_coef_new[1]*x_graph_max
	
	variable x_graph_min_after
	variable x_graph_max_after
	variable y_graph_min_after
	variable y_graph_max_after	

	if(y_graph_x_max_fit >y_graph_x_min_fit)
		y_graph_max_after =y_graph_x_max_fit
		y_graph_min_after = y_graph_x_min_fit
	else
		y_graph_min_after =y_graph_x_max_fit
		y_graph_max_after = y_graph_x_min_fit	
	endif
	
	if(y_graph_max_after > y_graph_max ||   y_graph_min_after > y_graph_x_min_fit)
		x_graph_min_after= (y_graph_min-wave_coef_new[0])/wave_coef_new[1]
		x_graph_max_after= (y_graph_max-wave_coef_new[0])/wave_coef_new[1]
		if(x_graph_max_after < x_graph_min_after)
			
			y_graph_max_after = x_graph_min_after
			x_graph_min_after = x_graph_max_after
			x_graph_max_after =  y_graph_max_after
			
			
		endif
	else 
		x_graph_min_after = x_graph_min
		x_graph_max_after = x_graph_max
	endif
	
	SetScale/P x x_graph_min_after,x_graph_max_after-x_graph_min_after,"", wave_fit_new
	wave_fit_new[0] =wave_coef_new[0]+wave_coef_new[1]*x_graph_min_after
	wave_fit_new[1] = wave_coef_new[0]+wave_coef_new[1]*x_graph_max_after
		
	if(FindListItem(name_savedata, wavelist_in_current_graph)== -1)
		appendtograph wave_fit_new  
		if(typ == 1 ||typ == 2)
			ModifyGraph rgb($(name_savedata))=(1,16019,65535)
		else
			ModifyGraph rgb($(name_savedata))=(3,52428,1)
		endif	
	endif
	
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
	DFREF data_folder = GetWavesDataFolderDFR(WaveRefIndexed("",0,1))

	Variable keys = GetKeyState(0)
	
	wave coef_BG   = data_folder:$("coef_BG")
	wave coef_edge = data_folder:$("coef_edge")
	
	variable x = (coef_edge[0] - coef_BG[0]) / (coef_BG[1]-coef_edge[1])
	string label_VBM = num2str(x)+" eV"
	
		
	switch(typ)	// numeric switch
		case 1:	// execute if case matches expression
			print "EVBM= "+label_VBM
			label_VBM= "\\f02E\\f00\\BVBM\\M = "+label_VBM
			TextBox/C/N=label_VBM/F=0/A=RC/X=4.0/Y=40.00/B=1 label_VBM
		
			variable/G data_folder:$(NameOfWave(WaveRefIndexed("",0,1))+"_VBM") =x
			Nvar VBM_UPS=root:Macro_VP:VBM_UPS
			VBM_UPS =x
			break		// exit from switch
		case 2:
			print "Ecutoff= "+label_VBM
			label_VBM= "\\f02E\\f00\\Bcut-off\\M = "+label_VBM
			TextBox/C/N=label_Ecutoff/F=0/A=RC/X=4.0/Y=29/B=1 label_VBM
			variable/G data_folder:$(NameOfWave(WaveRefIndexed("",0,1))+"_Ecutoff") =x
			Nvar Ecutoff_UPS=root:Macro_VP:Ecutoff_UPS
			Ecutoff_UPS =x
		
			break
		case 3:
			print "EA= "+label_VBM
			label_VBM= "EA = "+label_VBM
			TextBox/C/N=label_EA/F=0/A=LC/X=4.00/Y=28.00/B=1 label_VBM
			variable/G data_folder:$(NameOfWave(WaveRefIndexed("",0,1))+"_EA") =x
		
			Nvar EA_LEIPS=root:Macro_VP:EA_LEIPS
			EA_LEIPS =x
		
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
			variable/G data_folder:$(NameOfWave(WaveRefIndexed("",0,1))+"_EA") =x
		
			Nvar Eg_REELS=root:Macro_VP:Eg_REELS
			Eg_REELS =x
		
			break		
	endswitch
end

function calc_IP_VP()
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
	
	NewdataFolder/O/S $(Filename)	
	LoadWave/A/Q/J/K=2/V={"","\t,",0,0}/B=columnInfoStr Filepath
	print "output "+Filename

	 
	wave/T Fname=$(Filename)
	int i=0,j=0,k=0,l=0
	int numofw=numpnts(Fname)
	
	make/N=(numofw) Pointsplit
	
	for(i=0; i<numofw; i+=1)
	
		if(cmpstr(Fname[i],"")==0)
			Pointsplit[j]=i
			j +=1
		Endif
	endfor
	
	Redimension/N=(j) Pointsplit
	
	insertpoints 0,1, Pointsplit
	Pointsplit[0]=-1
	
	int numofw2=0
	
	string wav0="buf",wav1="",wav2="",wav3="",element=""
	variable x1,y1
	
	Struct Rect graph_pos		
	calc_graph_position(graph_pos)
			
	
	for(i=0; i<j; i+=1)
		wav1 = wav0 +num2str(i)
		Duplicate/RMD=[Pointsplit[i]+1, Pointsplit[i+1]-1] Fname, $(wav1)
		numofw=numpnts($(wav1))-5
		element=Fname[Pointsplit[i]+3]
		if(is_LEET_der ==1)
			element +="_der"
		else
		endif
		wav2=Filename+"_"+element+"_BE"
		wav3=Filename+"_"+element+"_CPS"
		make/N=(numofw) $(wav2)
		make/N=(numofw) $(wav3)
		wave/T wnam=$(wav1)
		wave Wavb1=$(wav2)
		wave Wavb2=$(wav3)
		for(k=0; k<numofw; k+=1)
			sscanf wnam[k+5], "%f,%f", x1,y1
			if(x1==0 && y1==0)
				deletepoints k, numofw-k,Wavb1
				deletepoints k, numofw-k,Wavb2
				break				
			Endif
			Wavb1[k]=x1
			Wavb2[k]=y1
				
		Endfor		
		killwaves $(wav1)
		xl=AddListItem(GetWavesDataFolder(Wavb1,2),xl,";",ItemsInList(xl))
		yl=AddListItem(GetWavesDataFolder(Wavb2,2),yl,";",ItemsInList(yl))

		Display /W=(graph_pos.left,graph_pos.top,graph_pos.right,graph_pos.bottom) Wavb2 vs Wavb1
		graph_style_LEET_VP()
			
		TextBox/C/N=text0/F=0/A=LC/X=3.00/Y=40.00 "\f01"+element
		waveclear wnam ,Wavb1,Wavb2
	Endfor
	killwaves Pointsplit, $(Filename)
	waveclear Fname
end


function get_last_wave_ref_for_VP(wave_last_Y_wave,wave_last_X_wave)
	wave &wave_last_Y_wave
	wave &wave_last_X_wave
	string trace_list =traceNameList("",";",1)
	variable num_of_wave = itemsinlist(trace_list)
	string name_last_mImZ_wave = stringfromlist(num_of_wave-1,trace_list)

	wave wave_last_Y_wave =TraceNameToWaveRef("",name_last_mImZ_wave)
	
	string name_last_ReZ_wave =replaceString("_CPS",GetWavesDataFolder(wave_last_Y_wave, 2),"_BE")
	wave wave_last_X_wave =$(name_last_ReZ_wave)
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

	
	variable index_Y_max=get_index_from_value(Y_wave_LEET_der,left_max)
	Cursor A, $(stringfromlist(1, tracenameList("",";",1+4))),index_Y_max-7
	Cursor B, $(stringfromlist(1, tracenameList("",";",1+4))),index_Y_max+7	
	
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
	variable index =1
	Make/D/O/N=4 root:Macro_VP:W_coef_Epeak_LEET_der
	wave wave_coef = root:Macro_VP:W_coef_Epeak_LEET_der
	CurveFit/NTHR=0 gauss,kwCWave=wave_coef CsrWaveRef(A)[pcsr(A), pcsr(B)] /X=CsrXWaveRef(A) /D
	string fitname = "fit_" + nameofwave(CsrWaveRef(A))
	ModifyGraph rgb($fitname)=(65535,0,0)
	ModifyGraph hideTrace($fitname)=0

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
	Evac_LEET_der =get_energy_of_bandpassfilter(type_bandpass)+W_coef[2]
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
	
	string name_of_X_axis =replaceString("_CPS",GetWavesDataFolder(wave_Y_axis, 2),"_BE")
	
	wave wave_X_axis =$(name_of_X_axis)
	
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
	Make/O/N=4 root:Macro_VP:UPS_analysis:Voltage_UPS_wave={-10,-7,-5,0}
	Make/O/N=4 root:Macro_VP:UPS_analysis:EVBM_UPS_wave={0,0,0,0}
	Make/O/N=3 root:Macro_VP:UPS_analysis:Ecutoff_UPS_wave={0,0,0}
	Make/O/N=3 root:Macro_VP:UPS_analysis:IP_UPS_wave={0,0,0}
	Make/O/N=3 root:Macro_VP:UPS_analysis:Voltage_for_IP_UPS_wave={-10,-7,-5}
	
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
	Voltage_for_IP_UPS_wave =Voltage_UPS_wave
		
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
	Make/D/O/N=2 root:Macro_VP:UPS_analysis:wave_coef
	wave wave_coef = root:Macro_VP:UPS_analysis:wave_coef
	CurveFit/NTHR=0/X=1 line,kwCWave=root:Macro_VP:UPS_analysis:wave_coef wave_y /X=wave_x /D
	TextBox/C/N=text_fit/F=0/A=MC/X=9.25/Y=-32.94 "y = "+num2str(round(wave_coef[1]*1000)*0.001)+"x + "+num2str(round(wave_coef[0]*1000)*0.001)+ " eV"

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
	Cursor A, $(stringfromlist(0, tracenameList("",";",1+4))),900
	Cursor B, $(stringfromlist(0, tracenameList("",";",1+4))),960
	Cursor C, $(stringfromlist(0, tracenameList("",";",1+4))),1500
	Cursor D, $(stringfromlist(0, tracenameList("",";",1+4))),1800
end


function put_cursor_for_IP_fitting()
	showinfo/CP={0,1,2,3}
	Cursor A, $(stringfromlist(0, tracenameList("",";",1+4))),1800
	Cursor B, $(stringfromlist(0, tracenameList("",";",1+4))),1900
	Cursor C, $(stringfromlist(0, tracenameList("",";",1+4))),2400
	Cursor D, $(stringfromlist(0, tracenameList("",";",1+4))),2800
	Cursor E, $(stringfromlist(0, tracenameList("",";",1+4))),780
	Cursor F, $(stringfromlist(0, tracenameList("",";",1+4))),800
	Cursor G, $(stringfromlist(0, tracenameList("",";",1+4))),300
	Cursor H, $(stringfromlist(0, tracenameList("",";",1+4))),500
end


function put_cursor_for_REELS_fitting()
	showinfo/CP={0,1}
	Cursor A, $(stringfromlist(0, tracenameList("",";",1+4))),242
	Cursor B, $(stringfromlist(0, tracenameList("",";",1+4))),232
	Cursor C, $(stringfromlist(0, tracenameList("",";",1+4))),264
	Cursor D, $(stringfromlist(0, tracenameList("",";",1+4))),271
end


function put_cursor_for_LEIPS_fitting()
	showinfo/CP={0,1}
	Cursor A, $(stringfromlist(0, tracenameList("",";",1+4))),100
	Cursor B, $(stringfromlist(0, tracenameList("",";",1+4))),130
	Cursor C, $(stringfromlist(0, tracenameList("",";",1+4))),5
	Cursor D, $(stringfromlist(0, tracenameList("",";",1+4))),20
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

	DFREF data_folder

	String wavelist_in_current_graph = TraceNameList("", ";", 1)
	wavelist_in_current_graph = ReplaceString("'", wavelist_in_current_graph, "")

	Wave Ywave = CsrWaveRef(A)
	Wave YwaveB = CsrWaveRef(B)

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

	Make/D/O/N=5 data_folder:$(name_of_coef)
	Wave wave_coef = data_folder:$(name_of_coef)

	wave_coef[0] = yMin
	wave_coef[1] = 0
	wave_coef[2] = yMax - yMin
	wave_coef[3] = (xMin + xMax) / 2
	wave_coef[4] = 0.10

	if (flgX)
		FuncFit/Q EFStep_KE wave_coef Ywave[p1, p2] /X=Xwave /D
	else
		FuncFit/Q EFStep_KE wave_coef Ywave[p1, p2] /D
	endif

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

	DFREF data_folder

	String wavelist_in_current_graph = TraceNameList("", ";", 1)
	wavelist_in_current_graph = ReplaceString("'", wavelist_in_current_graph, "")

	Wave Ywave = CsrWaveRef(A)
	Wave YwaveB = CsrWaveRef(B)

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

	Make/D/O/N=5 data_folder:$(name_of_coef)
	Wave wave_coef = data_folder:$(name_of_coef)

	wave_coef[0] = yMin
	wave_coef[1] = 0
	wave_coef[2] = yMax - yMin
	wave_coef[3] = (xMin + xMax) / 2
	wave_coef[4] = 0.10

	if (flgX)
		FuncFit/Q EFStep_BE wave_coef Ywave[p1, p2] /X=Xwave /D
	else
		FuncFit/Q EFStep_BE wave_coef Ywave[p1, p2] /D
	endif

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

	Wave Ywave = CsrWaveRef(A)
	if (!WaveExists(Ywave))
		Abort "Cursor A must be placed on the target wave."
	endif

	String baseName = NameOfWave(Ywave)
	FitEF_KE_AB(baseName + "_EF_fit_KE", "coef_EF_KE", 1486.6)
End


Function ButtonProc_FitEF_BE_AB(ctrlName) : ButtonControl
	String ctrlName

	Wave Ywave = CsrWaveRef(A)
	if (!WaveExists(Ywave))
		Abort "Cursor A must be placed on the target wave."
	endif

	String baseName = NameOfWave(Ywave)
	FitEF_BE_AB(baseName + "_EF_fit_BE", "coef_EF_BE")
End