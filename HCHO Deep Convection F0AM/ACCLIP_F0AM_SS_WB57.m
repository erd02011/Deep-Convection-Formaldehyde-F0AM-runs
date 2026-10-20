
% Box model setup to get steady state concentrations.


clear all %helps with memory

workingDir = '';%fileparts(mfilename('fullpath'));
makeplots = 1;
%% LOAD DATA

%if 0
% get it
theDate = '20220819';
runName = 'SSWB57_J_nofixNO';
filechem = 'ACCLIP-mrgWAS-WB57_merge_20220819_RG.ict';
file_ci = 'ACCLIP_Convective-Influence_WB57_20220819_R1_RF14.ict';
file_pic = 'ACCLIP-WAS-PIC_WB57_20220819_R0.ict';
file_j = 'ACCLIP_20220819_R0.txt';
%delete([fldr,'.DS_Store']);

 D = ICARTTreader(filechem);
 Dpic = ICARTTreader(file_pic);
 D.CO_WAS = Dpic.CO_WAS;
 D.CH4_WAS = Dpic.CH4_WAS;


 J = readtable(file_j);
J = table2struct(J,"ToScalar",true) ;
J.time_utc = J.time_utc_hrs.*3600;
xx = J.time_utc_hrs<0;
flds = fields(J);
for i = 1:length(flds)
J.(flds{i})(xx) = [];
end

flds = fields(J);
for i = 1:length(flds)
    D.(flds{i}) = interp1(J.time_utc,J.(flds{i}),D.Time_Start);
end


load("CH3OH_fit.mat")
methanol = fittedmodel; 
%D.CH3OH_TOGA = fittedmodel(D.CO_WAS);
load('C2H5OH_fit.mat')
ethanol = fittedmodel; 
%D.C2H5OH_TOGA = fittedmodel(D.CO_WAS);
load('Acetone_fit.mat')
acetone = fittedmodel; 
%D.Acetone_TOGA = fittedmodel(D.CO_WAS);
load('CH3CHO_fit.mat')
acetaldehyde = fittedmodel;


%for testing uncertainty bounds of predicted VOCs
 % ci = predint(methanol,D.CO_WAS,0.95,'observation','on');D.CH3OH_calc = ci(:,1);D.CH3OH_calc(isnan(D.CH3OH_calc) | D.CH3OH_calc<0)=0;
 % ci = predint(acetaldehyde,D.CO_WAS,0.95,'observation','on');D.CH3CHO_calc = ci(:,1);D.CH3CHO_calc(isnan(D.CH3CHO_calc) | D.CH3CHO_calc<0)=0;
 % ci = predint(ethanol,D.CO_WAS,0.95,'observation','on');D.C2H5OH_calc = ci(:,1);D.C2H5OH_calc(isnan(D.C2H5OH_calc) | D.C2H5OH_calc<0)=0;
 % ci = predint(acetone,D.CO_WAS,0.95,'observation','on');D.Acetone_calc = ci(:,1);D.Acetone_calc(isnan(D.Acetone_calc) | D.Acetone_calc<0)=0;

 
D.CH3OH_calc = methanol(D.CO_WAS);D.CH3OH_calc(isnan(D.CH3OH_calc) | D.CH3OH_calc<0)=0;
D.CH3CHO_calc = acetaldehyde(D.CO_WAS);D.CH3CHO_calc(isnan(D.CH3CHO_calc) | D.CH3CHO_calc<0)=0;
D.Isoprene_calc = isoprene(D.CO_WAS);D.Isoprene_calc(isnan(D.Isoprene_calc) | D.Isoprene_calc<0)=0;
D.Acetone_calc = acetone(D.CO_WAS);D.Acetone_calc(isnan(D.Acetone_calc) | D.Acetone_calc<0)=0;


flds = fields(D);
for ifld = 2:length(flds)
    xx = D.(flds{ifld})==-888;
    D.(flds{ifld})(xx)= nan;
end

required = {'T_MMS','P_MMS','H2O_DLH',...
    'O3','NO_LIF',...
    'CO_WAS','CH4_WAS','CH2O_ISAF','jO3','jNO2'};
i1 = true(size(D.Time_Start));
for j = 1:length(required)
    i1 = i1 & ~isnan(D.(required{j})) & D.(required{j})>0;
end

i = i1; 
D = structfun(@(x) x(i),D,'UniformOutput',0);

disp(['Total valid points is ' num2str(sum(i))])

save(fullfile(workingDir,'ModelInput.mat'),'D');


%% SOLAR PARAMETERS
doy = date2doy(datenum(theDate,'yyyymmdd'));
D.fdoy = doy + D.Time_Start/86400;

month = str2num(theDate(5:6));
day = str2num(theDate(7:8));

o = ones(size(D.Time_Start));

SolarParam.lat          = D.LAT_MMS; %degrees, range -90:90
SolarParam.lon          = D.LONG_MMS; %degrees, range -180:180
SolarParam.alt          = D.ALT_MMS; %meters
SolarParam.startTime    = [2022*o month*o day*o 0*o 0*o D.Time_Start]; %year month day hour min sec
SolarParam.nDays        = 3; %integer. Set to 1 for example, but should probably be longer (3 days or more) to reach steady state
SolarParam.resetConcDaily = 0; %flag for reinitializing to InitConc every 24 hours

%% METEOROLOGY

Met = {...
    'T'         D.T_MMS
    'P'         D.P_MMS
    'H2O'       D.H2O_DLH/1e6.*NumberDensity(D.P_MMS,D.T_MMS)
    'kdil'      0.5/86400

    % photolysis
    'jcorr'     {'J1','J4'};
    %'jcorr'      1 ;
    %     'SZA'           D.Solar_Zenith_Angle
    'ALT'           D.ALT_MMS
    'O3col'         300
    'albedo'        0.05

    'J1'    D.jO3 %JO3->O1D
    'J3'    D.jH2O2 %JH2O2
    'J4'    D.jNO2 %JNO2
    'J7'    D.jHNO2 %jHNO2_OH_NO_HARP
    'J8'    D.jHNO3 %jHNO3_OH_NO2_HARP
    

};

%% CHEMICAL CONCENTRATIONS


InitConc = {...
    %   names               conc(ppb)               HoldMe

    % INORGANICS
    'CO'        D.CO_WAS                      1
    'CH4'       D.CH4_WAS                 1
    'H2'        550                             1
    'O3'        D.O3                       1
    'OH'        .01/100                            0
    'HO2'       .01                             0
    %'HO2NO2'    D.HO2NO2_GTCIMS                    1
    

    'NO'        D.NO_LIF/1000                   1
    'NO2'       D.NO2_LIF/1000                        0
    %'HNO3'      D.HNO3_GTCIMS/1000                 1
    %
    %     % Nitrates
    'CH3NO3'    D.MeONO2_WAS/1000               1
    'C2H5NO3'   D.EtONO2_WAS/1000              1
    'IC3H7NO3'  D.iPropONO2_WAS/1000            1
    'NC3H7NO3'  D.nPropONO2_WAS/1000            0
    'SC4H9NO3'  D.x2ButONO2_WAS/1000            0
    'PEBNO3'    D.x2PeONO2_WAS/1000          0

    'PECNO3'    D.x3PeONO2_WAS/1000           0


    %     % sulfur
    'SO2'       D.SO2_LIF/1000                  1
    'DMS'       D.DMS_WAS/1000                  1
    %
    % %     % ALKANES
    'C2H6'      D.Ethane_WAS/1000               1
    'C3H8'      D.Propane_WAS/1000              1
    'NC4H10'    D.nButane_WAS/1000              1
    'IC4H10'    D.iButane_WAS/1000              1
    'NC5H12'    D.nPentane_WAS/1000             1
    'IC5H12'    D.iPentane_WAS/1000             1
    'NC6H14'    D.nHexane_WAS/1000              1
   



    % ALKENES/YNES
    
    'C2H2'      D.Ethyne_WAS/1000               1
   

    % AROMATICS



    'BENZENE'   D.Benzene_WAS/1000           1
    


    % TERPENES
    'C5H8'      D.Isoprene_WAS/1000             1
    


    % ALDEHYDES
    'CH3CHO'    D.CH3CHO_calc/1000              1
   
    'HCHO'  D.CH2O_ISAF/1000                   0
    

    % KETONES
    'CH3COCH3'  D.Acetone_calc/1000         1
  

    % ALCOHOLS
    'CH3OH'     D.CH3OH_calc/1000           1
    'C2H5OH'    D.C2H5OH_calc/1000         1
   
    };

%% De-NaN
% presumes missing data for non-critial species is below detection limit
nInit = length(D.Time_Start);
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
ModelOptions.TimeStamp      = D.Time_Start;
ModelOptions.GoParallel     = 1;
ModelOptions.FixNOx         = 0;

%% MODEL RUN

S = F0AM_ModelCore(Met,InitConc,ChemFiles,BkgdConc,ModelOptions,SolarParam);

%% FIGURES AND ANALYSIS

if makeplots

    %%%%% GET SPECIES NAMES FOR PLOTTING %%%%%
    % this is only necessary because this example includes multiple mechanisms.


    %%%%% J-VALUE SCALING %%%%%
    figure
    plot(S.Time,S.Met.jcorr,'b-',S.Time,D.ALT_MMS./10000,'k--')
    xlabel('UTC seconds of day')
    ylabel('Value')
    legend('jcorr','Alt (km)')
    % The scaling factor is around 0.7, highlighting the importance of getting your J-values right.

    %%%%% FORMALDEHYDE PRODUCTION/LOSS %%%%%
    % now lets see how we did with formaldehyde concentrations
    % some under-prediction is expected, since we only integrated for 1 day.

    PlotConc('HCHO',S)
    hold on
    plot(D.Time_Start,D.CH2O_ISAF./1000,'r-',...
        D.Time_Start,D.ALT_MMS./10000,'k--')
    legend('Mod','Obs','Alt (km)/10')

    S.Conc.NOx = S.Conc.NO;
    PlotConc('NO',S)
    hold on
    plot(D.Time_Start,(D.NO_LIF)./1000,'r-',...
        D.Time_Start,D.ALT_MMS./10000,'k--')
    legend('Mod','Obs','Alt (km)/10')

    figure
    scatter(D.CH2O_ISAF./1000,S.Conc.HCHO,36,log10(D.NO_LIF),'fill','MarkerEdgeColor','k')
    plot11
    xlabel('HCHO Obs (ppbv)')
    ylabel('HCHO Mod (ppbv)')
    c = colorbar('location','south');
    title(c,'log(NOx (pptv))')

    % Now let's look at sources and sinks of HCHO.
    % Note that radicals increase substantially in the plume.

    PlotRates('HCHO',S,5,'unit','ppb_h');

    % Methyl peroxy radical is clearly a major source, so let look at sources and sinks of that.
    % To simplify, let's just look at average values for in and out of plume, using CO as a tracer.

    plume = D.CO_WAS>150;
    PlotRatesAvg('CH3O2',S,6,'sumEq',1,'unit','ppb_h','pts2avg',plume)
    title('Plume CH3O2 Rates')
    xlim([-0.2 0.2])


    bkgd = D.CO_WAS<100 ;
    PlotRatesAvg('CH3O2',S,6,'sumEq',1,'unit','ppb_h','pts2avg',bkgd)
    title('Background CH3O2 Rates')
    xlim([-0.2 0.2])


    plume = D.CO_WAS>150;
    PlotRatesAvg('CH3CO3',S,6,'sumEq',1,'unit','ppb_h','pts2avg',plume)
    title('Plume CH3CO3 Rates')
    xlim([-0.2 0.2])

    bkgd = D.CO_WAS<100;
    PlotRatesAvg('CH3CO3',S,6,'sumEq',1,'unit','ppb_h','pts2avg',bkgd)
    title('Background CH3CO3 Rates')
    xlim([-0.2 0.2])



end %end makeplots if


