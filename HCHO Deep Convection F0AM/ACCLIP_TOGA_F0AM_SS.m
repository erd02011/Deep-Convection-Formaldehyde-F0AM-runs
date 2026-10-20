% Box model setup to get steady state concentrations.


clear all %helps with memory

workingDir = '';
makeplots = 1;
%% LOAD DATA

%if 0
% get it
theDate = '20220819';
runName = 'GV_SS_onlycalcVOC';
filechem = 'ACCLIP-TOGA_GV_20220819_R0_rf08.ict';
file_ci = 'ACCLIP_Convective-Influence_GV_20220819_R1_RF08.ict';
%delete([fldr,'.DS_Store']);

D = ICARTTmerge({filechem, file_ci},{'ACCLIP-TOGA','Start_Time_UTC'}); %merge to WAS


flds = fields(D);
for ifld = 1:length(flds)
    xx = D.(flds{ifld})==-888;
    D.(flds{ifld})(xx)= nan;
end

D.TVIR = D.TVIR + 273.15; %Celcius to Kelvin
required = {'jO3_O2_O1D_HARP','jNO2_NO_O3P_HARP','TVIR','PSXC','H2O_AERODYNE',...
    'O3_ppbv','NO_pptv','NO2_pptv',...
    'CO_PICARRO','Methane_PICARRO','CH2O_TOGA'};
i1 = true(size(D.Start_Time_UTC));
for j = 1:length(required)
    i1 = i1 & ~isnan(D.(required{j})) & D.(required{j})>0;
end

i = i1; 
D = structfun(@(x) x(i),D,'UniformOutput',0);

disp(['Total valid points is ' num2str(sum(i))])

save(fullfile(workingDir,'ModelInput.mat'),'D');


%% SOLAR PARAMETERS
doy = date2doy(datenum(theDate,'yyyymmdd'));
D.fdoy = doy + D.Start_Time_UTC/86400;

month = str2num(theDate(5:6));
day = str2num(theDate(7:8));

o = ones(size(D.Mid_Time_UTC));

SolarParam.lat          = D.GGLAT; %degrees, range -90:90
SolarParam.lon          = D.GGLON; %degrees, range -180:180
SolarParam.alt          = D.GGALT; %meters
SolarParam.startTime    = [2022*o month*o day*o 0*o 0*o D.Start_Time_UTC]; %year month day hour min sec
SolarParam.nDays        = 1; %integer. Set to 1 for example, but should probably be longer (3 days or more) to reach steady state
SolarParam.resetConcDaily = 0; %flag for reinitializing to InitConc every 24 hours

%% METEOROLOGY

Met = {...
    'T'         D.TVIR;
    'P'         D.PSXC
    'H2O'       D.H2O_AERODYNE/1e6.*NumberDensity(D.PSXC,D.TVIR)
    'kdil'      0.2/86400

    % photolysis
    'jcorr'         {'J1','J4'}
   
    'ALT'           D.GGALT
    'O3col'         300
    'albedo'        0.05

    'J1'    D.jO3_O2_O1D_HARP
    'J3'    D.jH2O2_OH_OH_HARP
    'J4'    D.jNO2_NO_O3P_HARP
    'J5'    D.jNO3_NO_O2_HARP
    'J6'    D.jNO3_NO2_O3P_HARP
    'J7'    D.jHNO2_OH_NO_HARP
    'J8'    D.jHNO3_OH_NO2_HARP
    'J11'   D.jCH2O_H_HCO_HARP
    'J12'   D.jCH2O_H2_CO_HARP
    'J13'   D.jCH3CHO_CH3_HCO_HARP
    'J14'   D.jPropanal_CH2CH3_HCO_HARP
    'J18'   D.jMAC_NoProductsSpecified_HARP/2
    'J19'   D.jMAC_NoProductsSpecified_HARP/2
    'J21'   D.jAcetone_CH3CO_CH3_HARP
    'J22'   D.jMEK_CH3CO_CH2CH3_HARP
    'J23'   D.jMVK_NoProductsSpecified_HARP/2
    'J24'   D.jMVK_NoProductsSpecified_HARP/2
    'J31'   D.jCHOCHO_H2_2CO_HARP
    'J32'   D.jCHOCHO_CH2O_CO_HARP
    'J33'   D.jCHOCHO_HCO_HCO_HARP
    'J34'   D.jCH3COCHO_CH3CO_HCO_HARP
    'J35'   D.j23Butanedione_NoProductsSpecified_HARP
    'J41'   D.jCH3OOH_CH3O_OH_HARP
    'J51'   D.jMeONO2_CH3O_NO2_HARP
    'J52'   D.jEthONO2_CH3CH2O_NO2_HARP
    'Jn10'  D.jHydroxyacetone_CH3CO_CH3O_HARP + D.jHydroxyacetone_CH3COO_CH3_HARP
    'Jn14'  D.jPAN_CH3COO2_NO2_HARP
    'Jn15'  D.jPAN_CH3COO_NO3_HARP
    'Jn19'  D.jN2O5_NO3_NO2_HARP
    'Jn21'  D.jHNO4_HO2_NO2_UvVisOnly_HARP
    'Jn32'  D.jCl2_Cl_Cl_HARP
    'Jn33'  D.jClO_Cl_O3P_HARP
    'Jn23'  D.jClNO2_Cl_NO2_HARP
    'Jn34'  D.jClONO2_Cl_NO3_HARP
    'Jn35'  D.jClONO2_ClO_NO2_HARP
    'Jn24'  D.jBr2_Br_Br_HARP
    'Jn25'  D.jBrO_Br_O_HARP
    'Jn26'  D.jHOBr_OH_Br_HARP
    'Jn27'  D.jBrNO2_Br_NO2_HARP
    'Jn29'  D.jBrONO2_BrO_NO2_HARP
    'Jn28'  D.jBrONO2_Br_NO3_HARP
    'Jn31'  D.jBrCl_Br_Cl_HARP
    'Jn30'  D.jCHBr3_NoProductsSpecified_HARP
    };

%% CHEMICAL CONCENTRATIONS


InitConc = {...
    %   names               conc(ppb)               HoldMe

    % INORGANICS
    'CO'        D.CO_PICARRO                      1
    'CH4'       D.Methane_PICARRO                 1
    'H2'        550                             1
    'O3'        D.O3_ppbv                       1
    'OH'        .01/100                            0
    'HO2'       .01                             0
    %'HO2NO2'    D.HO2NO2_GTCIMS                    1

    'NO'        D.NO_pptv/1000                   0
    'NO2'       D.NO2_pptv/1000                        0
    %'HNO3'      D.HNO3_GTCIMS/1000                 1
    %
    %     % Nitrates
    'CH3NO3'    D.MeONO2_TOGA/1000               1
    'C2H5NO3'   D.EthONO2_TOGA/1000              1
    'IC3H7NO3'  D.iPropONO2_AWAS/1000            0
    'NC3H7NO3'  D.nPropONO2_AWAS/1000            0
    'SC4H9NO3'  D.x2ButONO2_AWAS/1000            0
    'PEBNO3'    D.x2PeONO2_AWAS/1000          0

    'PECNO3'    D.x3PeONO2_AWAS/1000           0


    %     % sulfur
    
    'DMS'       D.DMS_AWAS/1000                  1
    
    % %     % ALKANES
    'C2H6'      D.Ethane_AWAS/1000               1
    'C3H8'      D.Propane_AWAS/1000              1
    'NC4H10'    D.nButane_AWAS/1000              1
    'IC4H10'    D.iButane_AWAS/1000              1
    'NC5H12'    D.nPentane_AWAS/1000             1
    'IC5H12'    D.iPentane_AWAS/1000             1
    'NC6H14'    D.nHexane_AWAS/1000              1
    'NC7H16'    D.nHeptane_TOGA/1000             1
    'NC8H18'    D.nOctane_TOGA/1000              1



    'M2PE'      D.x2MePentane_TOGA/1000         1
    'M3PE'      D.x3MePentane_TOGA/1000         1



    % ALKENES/YNES
    
    'C2H2'      D.Ethyne_AWAS/1000               1
   


    % AROMATICS


    'BENZENE'   D.Benzene_TOGA/1000           1
    'TOLUENE'   D.Toluene_TOGA/1000            1
    'EBENZ'     D.EthBenzene_TOGA/1000           1
    'MXYL'      D.mpXylene_TOGA/1000/2          1   % rough partitioning
    'PXYL'      D.mpXylene_TOGA/1000/2          1
    'OXYL'      D.oXylene_TOGA/1000             1



    % TERPENES
   'C5H8'      D.Isoprene_TOGA/1000             1
   'APINENE'   D.aPinene_TOGA/1000             1
   'BPINENE'   D.bPineneAndMyrcene_TOGA/1000      1   %not partitioned


    % ALDEHYDES
    'CH3CHO'    D.CH3CHO_TOGA/1000              1
    'C2H5CHO'   D.Propanal_TOGA/1000            1
    'C3H7CHO'   D.Butanal_TOGA/1000             1
    'IPRCHO'    D.iButanal_TOGA/1000            1
    'ACR'       D.Acrolein_TOGA/1000            1
    'C4ALDB'    D.x2Butenals_TOGA/1000               1  %MCM ONLY HAD TRANS FORM
    'HCHO'  D.CH2O_TOGA/1000                    0
            'HCHO'      D.CH2O_TOGA/1000
        'MGLYOX'    D.CH3COCHO_ACES_ppbv            1
        'GLYOX'     D.CHOCHO_ACES_ppbv              1

    % KETONES
    'CH3COCH3'  D.Acetone_TOGA/1000         1
    'MEK'       D.MEK_TOGA/1000             1
    'MACR'      D.MAC_TOGA/1000             1
    'MVK'       D.MVK_TOGA/1000             1

    % ALCOHOLS
    'CH3OH'     D.CH3OH_TOGA/1000           1
    'C2H5OH'    D.C2H5OH_TOGA/1000         1
    'IPROPOL'   D.iPropanol_TOGA/1000       1


    % ACIDS
    'CH3CO3H'   D.PAA_CIT/1000              1

    % ESTERS, ETHERS
    'CH3OCHO'   D.MeFormate_TOGA/1000              1
    'METHACET'  D.MeAcetate_TOGA/1000              1
    'ETHACET'   D.EthAcetate_TOGA/1000              1
         D.MePropionate_TOGA
    'MTBE'  D.MTBE_TOGA/1000              1

     FURANS
    'FURAN'     D.Furan_TOGA/1000           1
    'M2F'       D.x2MeFuran_TOGA/1000       1
    'M3F'       D.x3MeFuran_TOGA/1000       1

       

    % NITRILES
    'HCN'       D.HCN_TOGA/1000              1

    % PEROXIDES
    'H2O2'      D.H2O2_CIT/1000             1

    % SUNDRY
    'ETHOX'     D.EtO_TOGA/1000         1

    };

%% De-NaN
% presumes missing data for non-critial species is below detection limit
nInit = length(D.Start_Time_UTC);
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
ModelOptions.IntTime        = 3600; %update time, seconds (for solar cycle)
ModelOptions.SavePath       = fullfile(workingDir,[runName, '_',theDate,'.mat']);
ModelOptions.TimeStamp      = D.Start_Time_UTC;
ModelOptions.GoParallel     = 0;
ModelOptions.FixNOx         = 1;

%% MODEL RUN

S = F0AM_ModelCore(Met,InitConc,ChemFiles,BkgdConc,ModelOptions,SolarParam);

%% FIGURES AND ANALYSIS

if makeplots

    %%%%% GET SPECIES NAMES FOR PLOTTING %%%%%
    % this is only necessary because this example includes multiple mechanisms.


    %%%%% J-VALUE SCALING %%%%%
    figure
    plot(S.Time,S.Met.jcorr,'b-',S.Time,D.GGALT./10000,'k--')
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
    plot(D.Start_Time_UTC./3600,D.CH2O_TOGA./1000,'r-',...
        D.Start_Time_UTC./3600,D.GGALT./10000,'k--')
    legend('Mod','Obs','Alt (km)/10')

    figure;
    S.Conc.NOx = S.Conc.NO + S.Conc.NO2;
    PlotConc('NOx',S)
    hold on
    plot(D.Start_Time_UTC./3600,(D.NO_pptv+D.NO2_pptv)./1000,'r-',...
        D.Start_Time_UTC./3600,D.GGALT./10000,'k--')
    legend('Mod','Obs','Alt (km)/10')

    figure
    scatter(D.CH2O_TOGA./1000,S.Conc.HCHO,36,log10(D.NO2_pptv),'fill','MarkerEdgeColor','k')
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

    plume = D.CO_PICARRO>150;
    PlotRatesAvg('CH3O2',S,6,'sumEq',1,'unit','ppb_h','pts2avg',plume)
    title('Plume CH3O2 Rates')
    xlim([-0.2 0.2])


    bkgd = D.CO_PICARRO<100 ;
    PlotRatesAvg('CH3O2',S,6,'sumEq',1,'unit','ppb_h','pts2avg',bkgd)
    title('Background CH3O2 Rates')
    xlim([-0.2 0.2])

    PlotRatesAvg('CH3O',S,6,'sumEq',1,'unit','ppb_h','pts2avg',plume)
    title('Plume CH3O Rates')
    xlim([-0.2 0.2])

    plume = D.CO_PICARRO>150;
    PlotRatesAvg('CH3CO3',S,6,'sumEq',1,'unit','ppb_h','pts2avg',plume)
    title('Plume CH3CO3 Rates')
    xlim([-0.2 0.2])


    bkgd = D.CO_PICARRO<100 ;
    PlotRatesAvg('CH3O',S,6,'sumEq',1,'unit','ppb_h','pts2avg',bkgd)
    title('Background CH3O Rates')
    xlim([-0.2 0.2])


end %end makeplots if
%% RO2 

for i = 1:length(S.iRO2)
C_RO2.(S.Cnames{S.iRO2(i)}) = S.Conc.(S.Cnames{S.iRO2(i)});
end

RO2_species = fields(C_RO2);
cRO2 = struct2table(C_RO2);cRO2 = table2array(cRO2);

[sum_RO2_sort isum_RO2] = sort(nansum(cRO2,1),'descend');

sum_all = cumsum(sum_RO2_sort);
prct_RO2 = sum_all./sum_all(end);

most_important = isum_RO2(prct_RO2<=0.95);

other = isum_RO2(prct_RO2>0.95);
fRO2.species = RO2_species(most_important);
fRO2.prct = prct_RO2(prct_RO2<=0.95)';
fRO2 = struct2table(fRO2);


