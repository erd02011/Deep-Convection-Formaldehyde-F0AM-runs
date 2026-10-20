
% Box model setup to get steady state concentrations.


clear all %helps with memory

workingDir = '';%fileparts(mfilename('fullpath'));
makeplots = 1;
%% LOAD DATA

%if 0
% get it
runName = 'VOC_DC3_calc_min';
theDate = '20220529';
file_awas = ['DCOTSS-AWAS_ER2_',theDate,'_R0.ict'];
file_cafe = ['DCOTSS-CAFE-CH2O_ER2_',theDate,'_R0.ict'];
file_canoe = ['DCOTSS-CANOE-NO2_ER2_',theDate,'_R0.ict'];
file_hal = ['DCOTSS-HAL_ER2_',theDate,'_R0.ict'];
file_hupcrs = ['DCOTSS-HUPCRS-CO2-CH4-CO_ER2_',theDate,'_R1.ict'];
file_hwv = ['DCOTSS-HWV-H2O-01Hz_ER2_',theDate,'_R1.ict'];
file_met = ['DCOTSS-MetNav_ER2_',theDate,'_R0.ict'];
file_mms = ['DCOTSS-MMS-1HZ_ER2_',theDate,'_R0.ICT'];
file_palms = ['DCOTSS-PALMSng-PartType_ER2_',theDate,'_R1.ict'];
file_roze = ['DCOTSS-ROZE-O3-1Hz_ER2_',theDate,'_R0.ict'];
file_ucats = ['DCOTSS-UCATS-GC_ER2_',theDate,'_R0.ict'];
file_wi = ['DCOTSS-WI-H2OdD_ER2_',theDate,'_R2.ict'];

file_jvalues = ['DCOTSS-Jvalues_ER2_',theDate,'_R0.nc'];
%delete([fldr,'.DS_Store']);
files = {file_cafe, file_canoe, file_hal, ...
    file_hwv, file_met, file_mms, file_palms, file_roze, file_ucats};

D = ICARTTmerge(files,{'DCOTSS-MMS-1HZ','TIME_START'}); 
%merge to 60 s first
flds = fields(D);
x2avg = D.TIME_START;
for i = 1:length(flds)
    D.(flds{i})= BinAvg(x2avg,D.(flds{i}),10);
end




Dhup = ICARTTreader(file_hupcrs);
flds = fields(Dhup);
for i = 2:length(flds)
    xx = ~isnan(Dhup.(flds{i}));
    D.(flds{i})= interp1(Dhup.Time_Start(xx),Dhup.(flds{i})(xx),D.TIME_START);
end


Dwas = ICARTTreader(file_awas);
flds = fields(D);
for i = 2:length(flds)
    %for j = 1:length(Dwas.TIME_START)
        %xx = find(D.TIME_START>=Dwas.TIME_START(j) & D.TIME_START<=Dwas.TIME_STOP(j));
        %Dwas.(flds{i})(j) = nanmean(D.(flds{i})(xx));
        Dwas.(flds{i})= BinAvg(D.TIME_START,D.(flds{i}),[Dwas.TIME_START,Dwas.TIME_STOP]);
    %end
end
D = Dwas;



infon = ncinfo(file_jvalues);
for i = 1:length(infon.Variables)
    J.(['J',num2str(i)]) = ncread(file_jvalues,infon.Variables(i).Name);
end

flds = fields(J);
for i = 2:length(flds)
    D.(flds{i}) = interp1(J.J2,J.(flds{i}),D.TIME_MID);
end



flds = fields(D);

required = {'J11','J21','T_MMS','P_MMS','HHH_H2O',...
    'O3_ROZE','NO2_CANOE',...
    'CO_HUP','CH4_HUP','CH2O_CAFE','iPentane_AWAS'};
D.CH2O_CAFE(D.CH2O_CAFE<0) = 10;
D.iPentane_AWAS(D.iPentane_AWAS<=0) = 0.00001;

i1 = true(size(D.TIME_MID));
for j = 1:length(required)
    i1 = i1 & ~isnan(D.(required{j})) & D.(required{j})>=0;
end

i = i1; 
D = structfun(@(x) x(i),D,'UniformOutput',0);

disp(['Total valid points is ' num2str(sum(i))])

save(fullfile(workingDir,[runName,'.mat']),'D');


%% SOLAR PARAMETERS
doy = date2doy(datenum(theDate,'yyyymmdd'));
D.fdoy = doy + D.TIME_MID/86400;

month = str2num(theDate(5:6));
day = str2num(theDate(7:8));

o = ones(size(D.TIME_MID));

SolarParam.lat          = D.G_LAT_MMS; %degrees, range -90:90
SolarParam.lon          = D.G_LONG_MMS; %degrees, range -180:180
SolarParam.alt          = D.G_ALT_MMS; %meters
SolarParam.startTime    = [2022*o month*o day*o 0*o 0*o D.TIME_MID]; %year month day hour min sec
SolarParam.nDays        = 3; %integer. Set to 1 for example, but should probably be longer (3 days or more) to reach steady state
SolarParam.resetConcDaily = 0; %flag for reinitializing to InitConc every 24 hours

%% METEOROLOGY

Met = {...
    'T'         D.T_MMS
    'P'         D.P_MMS
    'H2O'       D.HHH_H2O/1e6.*NumberDensity(D.P_MMS,D.T_MMS)
    'kdil'      0.4/86400

    % photolysis
    'jcorr'         {'J1','J4'}
    %     'SZA'           D.Solar_Zenith_Angle
    'ALT'           D.G_ALT_MMS;
    'O3col'         D.J8;
    'albedo'        D.J5;

    'J1'    D.J11
    'J3'    D.J17
    'J4'    D.J21
    'J5'    D.J23 
    'J6'    D.J22 
    'J7'    D.J25 
    'J8'    D.J26 
    'J11'   D.J13 
    'J12'   D.J14 
    'J21'   D.J58 
    'J41'   D.J56
    'Jn14'  D.J60
    'Jn19'  D.J24
    'Jn21'  D.J27
    'Jn32'  D.J33
    'Jn33'  D.J31
    'Jn23'  D.J53
    'Jn24'  D.J71
    'Jn25'  D.J40
    'Jn26'  D.J45
    'Jn29'  D.J43;
    'Jn28'  D.J42
    'Jn31'  D.J52;
    };

%% CHEMICAL CONCENTRATIONS
load('VOCDC3fits.mat')

%uncertainty bounds test for calculated VOCs
 % ci = predint(methanol,D.iPentane_AWAS,0.95,'observation','on');D.CH3OH_calc = ci(:,1);D.CH3OH_calc(isnan(D.CH3OH_calc) | D.CH3OH_calc<0)=0;
 % ci = predint(acetaldehyde,D.iPentane_AWAS,0.95,'observation','on');D.CH3CHO_calc = ci(:,1);D.CH3CHO_calc(isnan(D.CH3CHO_calc) | D.CH3CHO_calc<0)=0;
 % ci = predint(isoprene,D.iPentane_AWAS,0.95,'observation','on');D.Isoprene_calc = ci(:,1);D.Isoprene_calc(isnan(D.Isoprene_calc) | D.Isoprene_calc<0)=0;
 % ci = predint(acetone,D.iPentane_AWAS,0.95,'observation','on');D.Acetone_calc = ci(:,1);D.Acetone_calc(isnan(D.Acetone_calc) | D.Acetone_calc<0)=0;

D.CH3OH_calc = methanol(D.iPentane_AWAS);D.CH3OH_calc(isnan(D.CH3OH_calc) | D.CH3OH_calc<0)=0;
D.CH3CHO_calc = acetaldehyde(D.iPentane_AWAS);D.CH3CHO_calc(isnan(D.CH3CHO_calc) | D.CH3CHO_calc<0)=0;
D.Isoprene_calc = isoprene(D.iPentane_AWAS);D.Isoprene_calc(isnan(D.Isoprene_calc) | D.Isoprene_calc<0)=0;
D.Acetone_calc = acetone(D.iPentane_AWAS);D.Acetone_calc(isnan(D.Acetone_calc) | D.Acetone_calc<0)=0;
D.C2H5OH_calc = ethanol(D.iPentane_AWAS);D.CH3OH_calc(isnan(D.CH3OH_calc) | D.CH3OH_calc<0)=0;

InitConc = {...
    %   names               conc(ppb)               HoldMe

    % INORGANICS
    'CO'        D.CO_HUP                    1
    'CH4'       D.CH4_HUP                 1
    'H2'        550                             1
    'O3'        D.O3_ROZE                       1
    'OH'        .01/100                            0
    'HO2'       .01                             0
    
   

    'NO'        D.NO2_CANOE*2/1000                   0
    'NO2'       D.NO2_CANOE/1000                        1
    
    %     % Nitrates
    'CH3NO3'    D.MeONO2_AWAS/1000               1
    'C2H5NO3'   D.EtONO2_AWAS/1000              1
    'IC3H7NO3'  D.iPropONO2_AWAS/1000            0
    'NC3H7NO3'  D.nPropONO2_AWAS/1000            0
    'SC4H9NO3'  D.x2ButONO2_AWAS/1000            0
    'PEBNO3'    D.x2PeONO2_AWAS/1000          0

    'PECNO3'    D.x3PeONO2_AWAS/1000           0


    %     % sulfur
    
    'DMS'       D.DMS_AWAS/1000                  1
    %
    % %     % ALKANES
    'C2H6'      D.Ethane_AWAS/1000               1
    'C3H8'      D.Propane_AWAS/1000              1
    'NC4H10'    D.nButane_AWAS/1000              1
    'IC4H10'    D.iButane_AWAS/1000              1
    'NC5H12'    D.nPentane_AWAS/1000             1
    'IC5H12'    D.iPentane_AWAS/1000             1
    'NC6H14'    D.nHexane_AWAS/1000              1
   

    % ALKENES/YNES
    
    'C2H2'      D.Ethyne_AWAS/1000               1
    


    % AROMATICS



    'BENZENE'   D.Benzene_AWAS/1000           1
    

   



    % TERPENES
    'C5H8'      D.Isoprene_calc/1000             1
    


    % ALDEHYDES
    'CH3CHO'     D.CH3CHO_calc/1000           1

    'HCHO'  D.CH2O_CAFE/1000                    0
    
    % KETONES
    'CH3COCH3'  D.Acetone_calc/1000         1


    % ALCOHOLS
    'CH3OH'     D.CH3OH_calc/1000          1
    

    };

%% De-NaN
% presumes missing data for non-critial species is below detection limit
nInit = length(D.TIME_MID);
missingVarFlag = nan(nInit,length(InitConc));
for i = 1:length(InitConc)
    if iscell(InitConc{i,2})
        j = false(nInit,1);
    else
        j = isnan(InitConc{i,2}) | InitConc{i,2}<0;
        InitConc{i,2}(j) = 0;
    end
    missingVarFlag(:,i) = j;
end


%% CHEMISTRY

ChemFiles = {...
    'MCMv331_K(Met)';
    'MCMv331_J(Met,2)';
    'MCMv331_AllRxns_NOAABB';
    'CH4_O1D';...
    'HO2NO2_hv';...
    'CH3O2_OH';...
    %     'Slow_PAA_OH';...
    'k_AlkanesOH_JPL2020';...
    %     'Halogens_MECCA';...
    % 'C3H4_OH';
    };

%% DILUTION CONCENTRATIONS

BkgdConc = {...
    %   names               values
    'DEFAULT'           0         ;... %0 for all zeros, 1 to use InitConc

    };

%% OPTIONS

ModelOptions.Verbose        = 2;
ModelOptions.EndPointsOnly  = 1;
ModelOptions.LinkSteps      = 0;
ModelOptions.IntTime        = 600; %update time, seconds (for solar cycle)
ModelOptions.SavePath       = fullfile(workingDir,[runName,'_',theDate,'.mat']);
ModelOptions.TimeStamp      = D.TIME_MID;
ModelOptions.GoParallel     = 0;
ModelOptions.FixNOx         = 0;

%% MODEL RUN

S = F0AM_ModelCore(Met,InitConc,ChemFiles,BkgdConc,ModelOptions,SolarParam);

%% FIGURES AND ANALYSIS

if makeplots

    %%%%% GET SPECIES NAMES FOR PLOTTING %%%%%
    % this is only necessary because this example includes multiple mechanisms.


    %%%%% J-VALUE SCALING %%%%%
    figure
    plot(S.Time,S.Met.jcorr,'b-',S.Time,D.G_ALT_MMS./10000,'k--')
    xlabel('UTC seconds of day')
    ylabel('Value')
    legend('jcorr','Alt (km)')
    % The scaling factor is around 0.7, highlighting the importance of getting your J-values right.

    %%%%% FORMALDEHYDE PRODUCTION/LOSS %%%%%
    % now lets see how we did with formaldehyde concentrations
    % some under-prediction is expected, since we only integrated for 1 day.

    figure;
    PlotConc('HCHO',S)
    hold on
    plot(D.TIME_MID./3600,D.CH2O_CAFE./1000,'r-',...
        D.TIME_MID./3600,D.G_ALT_MMS./20000,'k--')
    legend('Mod','Obs','Alt (km)/20')

    figure;
    S.Conc.NOx = S.Conc.NO + S.Conc.NO2;
    PlotConc('NOx',S)
    hold on
    plot(D.TIME_MID./3600,(D.NO2_CANOE)./1000,'r-',...
        D.TIME_MID./3600,D.G_ALT_MMS./20000,'k--')
    legend('Mod','Obs','Alt (km)/20')

    figure;
    scatter(D.CH2O_CAFE./1000,S.Conc.HCHO,36,log10(D.NO2_CANOE),'fill','MarkerEdgeColor','k')
    plot11
    xlabel('HCHO Obs (ppbv)')
    ylabel('HCHO Mod (ppbv)')
    c = colorbar('location','south');
    title(c,'log(NOx (ppbv))')

    % Now let's look at sources and sinks of HCHO.
    % Note that radicals increase substantially in the plume.

    PlotRates('HCHO',S,5,'unit','ppb_h');

    % Methyl peroxy radical is clearly a major source, so let look at sources and sinks of that.
    % To simplify, let's just look at average values for in and out of plume, using CO as a tracer.

    plume = D.CO_HUP>70;
    PlotRatesAvg('CH3O2',S,6,'sumEq',1,'unit','ppb_h','pts2avg',plume)
    title('Plume CH3O2 Rates')
    xlim([-0.02 0.02])


    bkgd = D.CO_HUP<50 ;
    PlotRatesAvg('CH3O2',S,6,'sumEq',1,'unit','ppb_h','pts2avg',bkgd)
    title('Background CH3O2 Rates')
    xlim([-0.02 0.02])

    PlotRatesAvg('CH3O',S,6,'sumEq',1,'unit','ppb_h','pts2avg',plume)
    title('Plume CH3O Rates')
    xlim([-0.02 0.02])

    plume = D.CO_HUP>70;
    PlotRatesAvg('CH3CO3',S,6,'sumEq',1,'unit','ppb_h','pts2avg',plume)
    title('Plume CH3CO3 Rates')
    xlim([-0.02 0.02])


    bkgd = D.CO_HUP<50 ;
    PlotRatesAvg('CH3O',S,6,'sumEq',1,'unit','ppb_h','pts2avg',bkgd)
    title('Background CH3O Rates')
    xlim([-0.02 0.02])

end %end makeplots if


