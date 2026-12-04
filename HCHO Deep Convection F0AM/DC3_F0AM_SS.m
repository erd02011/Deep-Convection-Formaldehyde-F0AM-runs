% SUPPLEMENTARY CODE: F0AM model setup for DCOTSS steady-state run
% This shared version is intended to document the model setup used in the study.
% Required observational data files, F0AM, and project-specific MATLAB functions
% are not included; see README.md for dependencies and run notes and main text .

%20261204 initial file upload

clear all %helps with memory

workingDir = fullfile(fileparts(mfilename('fullpath')), 'output'); % Portable output folder
if ~exist(workingDir, 'dir'); mkdir(workingDir); end
makeplots = 1; %flag to plot stuff
%% LOAD DATA

runName = 'DC3_DC8_SS';
theDate = '20120529';

file_chem = ['dc3-mrgWAS-dc8_merge_',theDate,'_R10.ict'];
%delete([fldr,'.DS_Store']);


D = ICARTTreader(file_chem); %merge to WAS

flds = fields(D);

required = {'JO3O2O1D','JNO2NOO3P','TEMPERATURE','PRESSURE','H2O_vapor_DLH',...
    'O3_ESRL','NO2_TDLIF','NO_ESRL'...
    'CO_DACOM','CH4_DACOM','CH2O_DFGAS'};
i1 = true(size(D.STARTTIME));
for j = 1:length(required)
    i1 = i1 & ~isnan(D.(required{j})) & D.(required{j})>0;
end

i = i1; 
D = structfun(@(x) x(i),D,'UniformOutput',0);

disp(['Total valid points is ' num2str(sum(i))])

save(fullfile(workingDir,[runName,'.mat']),'D');


%% SOLAR PARAMETERS
doy = date2doy(datenum(theDate,'yyyymmdd'));
D.fdoy = doy + D.STARTTIME/86400;

month = str2num(theDate(5:6));
day = str2num(theDate(7:8));

o = ones(size(D.STARTTIME));

SolarParam.lat          = D.GPS_LAT_MMS; %degrees, range -90:90
SolarParam.lon          = D.GPS_LON_MMS; %degrees, range -180:180
SolarParam.alt          = D.GPS_ALT_MMS.*1000; %kilometers
SolarParam.startTime    = [2012*o month*o day*o 0*o 0*o D.STARTTIME]; %year month day hour min sec
SolarParam.nDays        = 3; %integer. Set to 1 for example, but should probably be longer (3 days or more) to reach steady state
SolarParam.resetConcDaily = 0; %flag for reinitializing to InitConc every 24 hours

%% METEOROLOGY

Met = {...
    'T'         D.TEMPERATURE
    'P'         D.PRESSURE
    'H2O'       D.H2O_vapor_DLH/1e6.*NumberDensity(D.PRESSURE,D.TEMPERATURE)
    'kdil'      0.4/86400

    % photolysis
    'jcorr'         1; %not correcting here because some funkiness in the scaling at high SZA
    'ALT'           D.GPS_ALT_MMS;
    'O3col'         300;
    'albedo'        0.05;

     'J1'    D.JO3O2O1D
  
     'J4'    D.JNO2NOO3P
   
   
    };

%% CHEMICAL CONCENTRATIONS


InitConc = {...
    %   names               conc(ppb)               HoldMe

    % INORGANICS
    'CO'        D.CO_DACOM                    1
    'CH4'       D.CH4_DACOM                 1
    'H2'        550                             1
    'O3'        D.O3_ESRL                    1
    'OH'        D.OH_HOx/1000                            0
    'HO2'       D.HO2_HOx/1000                             0
    'H2O2'      D.H2O2_CIT/1000                        0

    'NO'        D.NO_ESRL                  0
    'NO2'       D.NO2_TDLIF/1000                        0
    'HNO3'      D.HNO3_CIT/1000                 0
    %
    %     % Nitrates
    'CH3NO3'    D.MeONO2_WAS/1000               1
    'C2H5NO3'   D.EtONO2_WAS/1000              1
    'IC3H7NO3'  D.iPrONO2_WAS/1000            1
    'NC3H7NO3'  D.nPrONO2_WAS/1000            1
    'SC4H9NO3'  D.n2BuONO2_WAS/1000            1
    'PEBNO3'    D.n2PenONO2_WAS/1000          1

    'PECNO3'    D.n3PenONO2_WAS/1000           1


    'NISOPNO3'    D.ISOPN_CIT/1000              0
    'NOA'       D.PropanoneNitrate_CIT/1000     0
    

    %     % sulfur
    
    'DMS'       D.DMS_WAS/1000                  1
   
    % %     % ALKANES
    'C2H6'      D.Ethane_WAS/1000               1
    'C3H8'      D.Propane_WAS/1000              1
    'NC4H10'    D.nButane_WAS/1000              1
    'IC4H10'    D.iButane_WAS/1000              1
    'NC5H12'    D.nPentane_WAS/1000             1
    'IC5H12'    D.iPentane_WAS/1000             1
    'NC6H14'    D.nHexane_WAS/1000              1
    'NC7H16'    D.nHeptane_WAS/1000             1
    

    'M2PE'      D.n2Methylpentane_WAS/1000         1
    'M3PE'      D.n3Methylpentane_WAS/1000         1


    % ALKENES/YNES
        'C2H4'      D.Ethene_WAS/1000               1
    'C2H2'      D.Ethyne_WAS/1000               1
    

    % AROMATICS


    'BENZENE'   D.Benzene_PTRMS          1
    'TOLUENE'   D.Toluene_PTRMS         0

   

    % TERPENES
    'C5H8'      D.Isoprene_PTRMS             1
    'APINENE'   D.Monoterpenes_PTRMS/2           0
    'BPINENE'   D.Monoterpenes_PTRMS/2      0   %not partitioned


    % ALDEHYDES
    'CH3CHO'    D.Acetaldehyde_PTRMS          1
    

    'HCHO'  D.CH2O_DFGAS/1000                    0
    'GLYOX'     D.GLYC_CIT/1000             0

    % KETONES
    'CH3COCH3'  D.AcetonePropanal_PTRMS        1
    'ACETOL'    D.Hydroxyacetone_CIT/1000        0
    
    'MVK'       D.MVKMAC_PTRMS.*3./4                     0
    'MACR'      D.MVKMAC_PTRMS./4                     0


    % ALCOHOLS
    'CH3OH'     D.Methanol_PTRMS          1
  
    % organic peroxides
    'CH3CO3H'   D.PeroxyaceticAcid_CIT/1000              0
    'CH3OOH'     D.CH3OOH_CIT/1000                     0
    'ISOPAOOH'    D.ISOPOOH_CIT.*0.6/1000               0
    'ISOPBOOH'    D.ISOPOOH_CIT.*0.3/1000               0
    'ISOPCOOH'    D.ISOPOOH_CIT.*0.05/1000               0
    'ISOPDOOH'    D.ISOPOOH_CIT.*0.05/1000               0
    
    % ESTERS, ETHERS
    
    'IEPOXA'      D.IEPOX_CIT.*0.65/3000             0
    'IEPOXB'    D.IEPOX_CIT.*0.3/3000            0
    'IEPOXC'    D.IEPOX_CIT.*0.05/3000             0
    };

%% De-NaN
% presumes missing data for non-critial species is below detection limit
nInit = length(D.STARTTIME);
missingVarFlag = nan(nInit,length(InitConc));
for i = 1:length(InitConc)
    if iscell(InitConc{i,2})
        j = false(nInit,1);
    else
        j = isnan(InitConc{i,2}) | InitConc{i,2}<0;
        InitConc{i,2}(j) = 1e-9;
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
    'k_AlkanesOH_JPL2020';...%revised reaction scheme for OH + alkanes from JPL 2020
    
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
ModelOptions.SavePath       = fullfile(workingDir,[runName, '_',theDate,'.mat']);
ModelOptions.TimeStamp      = D.STARTTIME;
ModelOptions.GoParallel     = 1;
ModelOptions.FixNOx         = 1;

%% MODEL RUN

S = F0AM_ModelCore(Met,InitConc,ChemFiles,BkgdConc,ModelOptions,SolarParam);

%% FIGURES AND ANALYSIS

if makeplots

    %%%%% GET SPECIES NAMES FOR PLOTTING %%%%%
    % this is only necessary because this example includes multiple mechanisms.


    %%%%% J-VALUE SCALING %%%%%
    figure
    plot(S.Time,S.Met.jcorr,'b-',S.Time,D.GPS_ALT_MMS./10000,'k--')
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
    plot(D.STARTTIME./3600,D.CH2O_DFGAS./1000,'r-',...
        D.STARTTIME./3600,D.GPS_ALT_MMS,'k--')
    legend('Mod','Obs','Alt (km)/10')

    figure;
    S.Conc.NOx = S.Conc.NO + S.Conc.NO2;
    PlotConc('NOx',S)
    hold on
    plot(D.STARTTIME./3600,(D.NO2_TDLIF./1000 + D.NO_ESRL),'r-',...
        D.STARTTIME./3600,D.GPS_ALT_MMS,'k--')
    legend('Mod','Obs','Alt (km)/10')

    figure;
    PlotConc('NO',S)
    hold on
    plot(D.STARTTIME./3600,(D.NO_ESRL),'r-',...
        D.STARTTIME./3600,D.GPS_ALT_MMS,'k--')
    legend('Mod','Obs','Alt (km)/10')

    figure;
    PlotConc('NO2',S)
    hold on
    plot(D.STARTTIME./3600,(D.NO2_TDLIF./1000),'r-',...
        D.STARTTIME./3600,D.GPS_ALT_MMS,'k--')
    legend('Mod','Obs','Alt (km)/10')

    S.Conc.HOx = S.Conc.OH + S.Conc.HO2;
    figure;
    PlotConc('HOx',S)
    hold on
    plot(D.STARTTIME./3600,(D.OH_HOx + D.HO2_HOx)./1000,'r-',...
        D.STARTTIME./3600,D.GPS_ALT_MMS,'k--')
    legend('Mod','Obs','Alt (km)/10')

    figure
    scatter(D.CH2O_DFGAS./1000,S.Conc.HCHO,36,log10(D.NO2_TDLIF),'fill','MarkerEdgeColor','k')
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

    plume = D.CO_DACOM>100;
    PlotRatesAvg('CH3O2',S,6,'sumEq',1,'unit','ppb_h','pts2avg',plume)
    title('Plume CH3O2 Rates')
    xlim([-0.2 0.2])


    bkgd = D.CO_DACOM<100 ;
    PlotRatesAvg('CH3O2',S,6,'sumEq',1,'unit','ppb_h','pts2avg',bkgd)
    title('Background CH3O2 Rates')
    xlim([-0.2 0.2])

    PlotRatesAvg('CH3O',S,6,'sumEq',1,'unit','ppb_h','pts2avg',plume)
    title('Plume CH3O Rates')
    xlim([-0.2 0.2])

    plume = D.CO_DACOM>100;
    PlotRatesAvg('CH3CO3',S,6,'sumEq',1,'unit','ppb_h','pts2avg',plume)
    title('Plume CH3CO3 Rates')
    xlim([-0.2 0.2])


    bkgd = D.CO_DACOM<100 ;
    PlotRatesAvg('CH3O',S,6,'sumEq',1,'unit','ppb_h','pts2avg',bkgd)
    title('Background CH3O Rates')
    xlim([-0.02 0.02])

end %end makeplots if


