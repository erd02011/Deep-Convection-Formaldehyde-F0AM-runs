%% ACCLIP_F0AM_EastChinaLagrangian.m
% Setup to look at apparent first-order decays of VOC in recently-convected air from East China.
% 20231006 GMW

% to do
% test altitude sensitivity
% test water sensitivity
% further background tweaks?


load ACCLIP_AverageVerticalProfiles.mat %structure Dvp, see ACCLIP_AllAnalysis.m

altitude = 17; %km
i = round(Dvp.mean.ALT_MMS/1000) == altitude;

%% SOLAR PARAMETERS
%how did I choose this lat/lon? 
SolarParam.lat          = 32.6985; %degrees, range -90:90
SolarParam.lon          = 131.8070; %degrees, range -180:180
SolarParam.alt          = altitude*1000; %meters
SolarParam.startTime    = [2022 08 19 0 0 0]; %year month day hour min sec
SolarParam.nDays        = 10; %integer. Set to 1 for example, but should probably be longer (3 days or more) to reach steady state.
SolarParam.resetConcDaily = 0; %flag for reinitializing to InitConc every 24 hours

%% METEOROLOGY

M = NumberDensity(Dvp.mean.P_MMS(i),Dvp.mean.T_MMS(i));

Met = {...
    %   names        values
    'P'          Dvp.mean.P_MMS(i);...        %Pressure, mbar
    'T'          Dvp.mean.T_MMS(i);...        %Temperature, K
    'H2O'        Dvp.mean.H2O_DLH(i).*1e-6.*M;...     %water, molec/cm^3
    'kdil'       0.333/86400; ... ;...    %Dilution constant, /sec
    'jcorr'      1;...          %correction factor for j-values {nJO3,nJNO2}
    'ALT'        altitude*1000;...      %altitude, m
    'O3col'      280;...        %O3 column, DU
    'albedo'     0.06;...       %surface reflectance
    };

%% CHEMICAL CONCENTRATIONS

InitConc = {...
    %names      conc(ppb)   HoldMe
    'CH4'       2130        0;...
    'H2'        550         1;... %guess
    'CO'        240         0;...
    'O3'        85          0;...
    'H2O2'      0.1         0;... %guess
    'OH'        1e-6        0;
    %NOy
    'NO'        0.320       0;...
    'NO2'       0.14        0;...

    'CH3NO3'    0.007       0;...
    'C2H5NO3'   0.002       0;...
    
    % alkanes
    'C2H6'      1.46        0;...
    'C3H8'      0.63        0;...
    'NC4H10'    0.35        0;...
    'IC4H10'    0.19        0;...
    'NC5H12'    0.10        0;...
    'IC5H12'    0.13        0;...
    'NC6H14'    0.015        0;...
    
    % alkenes/alkynes
    'C2H2'      0.719        0;...
    'C2H4'      0           0;... %TOGA?
    'C3H6'      0           0;...
    %     'C5H8'          0    0;...

 %aromatics
    'BENZENE'   0.16        0;...


    % oxygenates
    'HCHO'      0.30       0;...
%      'CH3OOH'        ??      0;...
%     'CH3COCH3'      ??     0;...
    'CH3OH'         1       0;
     'CH3CHO'        0.150  0;...

 

  

    };


%% CHEMISTRY
ChemFiles = {...
    'MCMv331_K(Met)';...
    'MCMv331_J(Met,2)';...
    'MCMv331_ACCLIP';...
    'CH4_O1D';...
    'HO2NO2_hv';...
    'CH3O2_OH';...
%     'Slow_PAA_OH';...
    'k_AlkanesOH_JPL2020';...
%     'Halogens_MECCA';...
    'XtoHCHO';...
    };

%% DILUTION


% backgrounds 
BkgdConc = {...
%   names           values (ppbv)
    'DEFAULT'       0;...   %0 for all zeros, 1 to use InitConc
    'CH4'           1990;...
    'CO'            78;...
    'C2H6'          0.75;...
    'C2H2'          0.13;...
    'C3H8'          0.13;...
    'NC4H10'        0.01;...
    'IC4H10'        0.005;...
    'NC5H12'        0.002;...
    'IC5H12'        0.001;...
    'NC6H14'        0.001;...
    'HCHO'          0.04;...
    'O3'            174;...
    'NO'            0.41;...
    'NO2'           0.04;...
    'BENZENE'       0.004;...
    'CH3NO3'        0.003;...
    'C2H5NO3'       0.0005;...
    %'X'             20;...
    };

%% MODEL OPTIONS

ModelOptions.Verbose        = 4; %flag for verbose command window output
ModelOptions.EndPointsOnly  = 0; %flag for concentration and rate outputs
ModelOptions.LinkSteps      = 0; %flag for using end-points of one run to initialize next run
ModelOptions.SavePath       = ''; %partial or full path or empty
ModelOptions.IntTime        = 3600;
ModelOptions.GoParallel     = 0;
ModelOptions.FixNOx         = 0;

%% MODEL RUN
% Now we call the model. Note this may take several minutes to run, depending on your system.
% Output will be saved in the "SavePath" above and will also be written to the structure S.
% Let's also throw away the inputs (don't worry, they are saved in the output structure).

S = F0AM_ModelCore(Met,InitConc,ChemFiles,BkgdConc,ModelOptions,SolarParam);

clear Met InitConc ChemFiles BkgdConc ModelOptions SolarParam

%% PLOTTING AND ANALYSIS

load ACCLIP_EastChinaDecays.mat %table "T"

% VOC decays
% ch4, co, ethyne, ethane, prop, nbut, ibut, npent, ipent, hex, hcho, O3. NOx?
% nitrates?

figure('position',[0.03 0.1 0.7 0.8])
t = tiledlayout(4,4,'TileSpacing','compact','Padding','Compact');

%row 1
nexttile
plot(S.Time/86400,S.Conc.CH4,'r-','linewidth',2)
hold on
plot(T.Age_days,T.CH4_WAS,'kx-','linewidth',2)
ylabel('CH4/ppbv')
legend('Model','Obs')

nexttile
plot(S.Time/86400,S.Conc.CO,'r-','linewidth',2)
hold on
plot(T.Age_days,T.CO_COMA,'kx-','linewidth',2)
ylabel('CO/ppbv')

nexttile
plot(S.Time/86400,S.Conc.C2H6,'r-','linewidth',2)
hold on
plot(T.Age_days,T.Ethane_WAS/1000,'kx-','linewidth',2)
ylabel('C2H6/ppbv')

nexttile
plot(S.Time/86400,S.Conc.BENZENE,'r-','linewidth',2)
hold on
plot(T.Age_days,T.Benzene_WAS/1000,'kx-','linewidth',2)
ylabel('Benzene/ppbv')

% row 2
nexttile
plot(S.Time/86400,S.Conc.C2H2,'r-','linewidth',2)
hold on
plot(T.Age_days,T.Ethyne_WAS/1000,'kx-','linewidth',2)
ylabel('C2H2/ppbv')

nexttile
plot(S.Time/86400,S.Conc.C3H8,'r-','linewidth',2)
hold on
plot(T.Age_days,T.Propane_WAS/1000,'kx-','linewidth',2)
ylabel('C3H8/ppbv')

nexttile
plot(S.Time/86400,S.Conc.NC4H10,'r-','linewidth',2)
hold on
plot(T.Age_days,T.nButane_WAS/1000,'kx-','linewidth',2)
ylabel('nC4H10/ppbv')

nexttile
plot(S.Time/86400,S.Conc.IC4H10,'r-','linewidth',2)
hold on
plot(T.Age_days,T.iButane_WAS/1000,'kx-','linewidth',2)
ylabel('iC4H10/ppbv')

% row 3
nexttile
plot(S.Time/86400,S.Conc.NC5H12,'r-','linewidth',2)
hold on
plot(T.Age_days,T.nPentane_WAS/1000,'kx-','linewidth',2)
ylabel('nC5H12/ppbv')

nexttile
plot(S.Time/86400,S.Conc.IC5H12,'r-','linewidth',2)
hold on
plot(T.Age_days,T.iPentane_WAS/1000,'kx-','linewidth',2)
ylabel('iC5H12/ppbv')

nexttile
plot(S.Time/86400,S.Conc.NC6H14,'r-','linewidth',2)
hold on
plot(T.Age_days,T.nHexane_WAS/1000,'kx-','linewidth',2)
ylabel('nC6H14/ppbv')

nexttile
plot(S.Time/86400,S.Conc.HCHO,'r-','linewidth',2)
hold on
plot(T.Age_days,T.CH2O_ISAF/1000,'kx-','linewidth',2)
ylabel('HCHO/ppbv')

% row 4
nexttile
plot(S.Time/86400,S.Conc.O3,'r-','linewidth',2)
hold on
plot(T.Age_days,T.O3,'kx-','linewidth',2)
ylabel('O3/ppbv')
xlabel('Time/days')

nexttile
plot(S.Time/86400,S.Conc.NO ,'r-','linewidth',2)
hold on
plot(T.Age_days,(T.NO_LIF)/1000,'kx-','linewidth',2)
ylabel('NO/ppbv')
xlabel('Time/days')

nexttile
plot(S.Time/86400,S.Conc.NO./S.Conc.NO2,'r-','linewidth',2)
hold on
plot(T.Age_days,T.NO_LIF./T.NO2_LIF,'kx-','linewidth',2)
ylabel('NO/NO2')
xlabel('Time/days')

nexttile
plot(S.Time/86400,S.Conc.CH3NO3,'r-','linewidth',2)
hold on
plot(T.Age_days,T.MeONO2_WAS/1000,'kx-','linewidth',2)
ylabel('CH3ONO2/ppbv')
xlabel('Time/days')

%% Replicate decay plots

% xnames = {'CItime','CH4_WAS','CO_COMA','Ethane_WAS','Ethyne_WAS','Propane_WAS','nButane_WAS','iButane_WAS','nPentane_WAS','iPentane_WAS','nHexane_WAS','CH2O_ISAF','Benzene_WAS'};
xnames = {'CH4','C2H6','CO','C2H2','C3H8','BENZENE','NC4H10','IC4H10','NC5H12','IC5H12','NC6H14','HCHO','CH3CHO','CH3OH'};
Nx = length(xnames);

% grab species
time = S.Time/86400;
yall=[];
for i = 1:Nx
    yall = [yall, S.Conc.(xnames{i})];
end
yall = real(log(yall./yall(1,:)));

% Fit decays
m = nan(Nx,1); b = m; r = m; sm = m; sb = m;
for i = 1:Nx
    y = yall(:,i);
    
    [m(i), b(i), r(i), sm(i), sb(i)] = lsqfity(time,y);
end

% plot decays
col = [rand(Nx,1) rand(Nx,1) rand(Nx,1)];%distColors(Nx);
leg = strrep(xnames,'_',' ');
figure('position',[0.0323    0.3000    0.7589    0.5000])
subplot(121)
hold all
set(gca,'colororder',col)
plot(time,yall,'.')
xlabel('CI age / days')
ylabel('log(X/X_0)')
legend(xnames)
grid on
box on

% add fit lines
x_pred = 0:14;
fit_pred = m * x_pred + b;
plot(x_pred,fit_pred,'-','linewidth',2)
legend(leg)

% pull out chemical lifetimes
k1OH = [];
for i = 1:Nx
    sprates = PlotRates(xnames{i},S,2);%,'plotme',0); %assumes OH is the top loss
    k1OH(:,i) = -sprates.Loss(:,1)./S.Conc.(xnames{i}); %effective firt order loss rate, /s
end

k1OH = mean(k1OH,1).*86400; %average, convert to days

% compare to lifetimes
x = 1./k1OH;
y = 1./-m;
subplot(122)
plot(x,y,'r^')
xlabel('Chemical Lifetime (days)')
ylabel('1/slope (days)')
text(x,y,xnames,'units','data','fontsize',10)
set(gca,'xscale','log','yscale','log')

load ObservedDecays.mat
hold on
plot(ObservedDecays.ChemicalLifetime,ObservedDecays.TotalLifetime,'bo')
legend('Model','Obs')
plot11

% reverse plot (loss rates)
figure
x = k1OH;
y = -m;
plot(x,y,'r^')
xlabel('Chemical Loss Rate (/day)')
ylabel('Total Loss Rate (/day)')
text(x,y,xnames,'units','data','fontsize',10)
hold on
plot(1./ObservedDecays.ChemicalLifetime,1./ObservedDecays.TotalLifetime,'bo')
legend('Model','Obs')
plot11



