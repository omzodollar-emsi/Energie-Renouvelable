clc;

%% Configuration optimale provisoire

PV_opt = 12;
Bat_opt = 50;
GE_opt = 6;

%% Simulation sur trois annees

N = 8760;
Ts = 3600;

t_long = (0:3*N-1)'*Ts;

simIn = Simulink.SimulationInput('ENRA2DC');

simIn = simIn.setVariable('PV_kWc',PV_opt);
simIn = simIn.setVariable('Bat_kWh',Bat_opt);
simIn = simIn.setVariable('Bat_kW',5);
simIn = simIn.setVariable('GE_kW',GE_opt);

simIn = simIn.setVariable('Charge_Telecom', ...
    timeseries(repmat(P_charge(:),3,1),t_long));

simIn = simIn.setVariable('Irradiance_PV', ...
    timeseries(repmat(G(:),3,1),t_long));

simIn = simIn.setVariable('Temperature_PV', ...
    timeseries(repmat(Tc(:),3,1),t_long));

simIn = simIn.setModelParameter( ...
    'StopTime',num2str(3*N*Ts));

outOpt = sim(simIn);

%% Extraction de la derniere annee

idx = (2*N+1:3*N)';
jours = (0:N-1)'/24;

PV = outOpt.log_PV_Bus.Data(idx);
Bat = outOpt.log_Bat_Bus.Data(idx);
SOC = outOpt.log_SOC.Data(idx);
GE = outOpt.log_GE_DC.Data(idx);
Fuel = outOpt.log_Fuel.Data(idx);
P_servie = outOpt.log_P_servie.Data(idx);
PNS = outOpt.log_P_non_servie.Data(idx);

%% Affichage des resultats

figure;

subplot(3,2,1)
plot(jours,PV);
title('Production PV');
ylabel('kW');
grid on;

subplot(3,2,2)
plot(jours,Bat);
title('Puissance batterie');
ylabel('kW');
grid on;

subplot(3,2,3)
plot(jours,SOC*100);
title('Etat de charge SOC');
ylabel('%');
ylim([0 100]);
grid on;

subplot(3,2,4)
plot(jours,GE);
title('Production du GE');
ylabel('kW');
grid on;

subplot(3,2,5)
plot(jours,Fuel);
title('Consommation diesel');
ylabel('L/h');
xlabel('Jours');
grid on;

subplot(3,2,6)
plot(jours,P_servie);
hold on;
plot(jours,P_charge,'--');
title('Continuite de service');
legend('Servie','Demandee');
ylabel('kW');
xlabel('Jours');
grid on;

sgtitle('Validation de la configuration optimale');

%% Verification

fprintf('Diesel annuel : %.2f L\n',sum(Fuel));

fprintf('Energie non servie : %.6f kWh\n',sum(PNS));

fprintf('SOC minimal : %.2f %%\n',min(SOC)*100);