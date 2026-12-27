clear;
clc;
close all;

%% 1. Parametres de simulation

Ts = 3600;
N = 8760;
t = (0:N-1)'*Ts;

%% 2. Importation de la charge

T = readtable('Profil_Charge_Telecom_8760.csv', ...
    'Delimiter',';', ...
    'NumHeaderLines',2, ...
    'ReadVariableNames',false);

P_charge = T{:,2};

assert(length(P_charge)==N);
assert(all(isfinite(P_charge)));

Charge_Telecom = timeseries(P_charge,t);

%% 3. Importation des donnees meteo

L = readlines('Laayoune_MN90_SYN_1.CSV');

% Extraction des 8760 lignes horaires
C = split(L(7:8766),";");

% Conversion des virgules decimales
M = str2double(replace(C(:,2:5),",","."));

GlobHor = M(:,1);
DiffHor = M(:,2);
T_amb   = M(:,3);
Vent    = M(:,4);

assert(size(M,1)==N);
assert(all(isfinite(M(:))));

% Verification du pas horaire
dates = datetime(C(:,1), ...
    'InputFormat','dd/MM/yyyy HH:mm');

assert(all(diff(dates)==hours(1)));

%% 4. Temperature des cellules PV

NOCT = 45; % Hypothese provisoire en degres C

G = GlobHor;

Tc = T_amb + ((NOCT-20)/800).*G;

%% 5. Signaux pour Simulink

Irradiance_PV = timeseries(G,t);

Temperature_PV = timeseries(Tc,t);

Temperature_Ambiante = timeseries(T_amb,t);

Vitesse_Vent = timeseries(Vent,t);

%% 6. Indicateurs

E_charge = sum(P_charge)*Ts/3600;

H_annuelle = sum(GlobHor)*Ts/3600000;

fprintf('Energie annuelle : %.2f kWh\n',E_charge);

fprintf('Irradiation annuelle : %.2f kWh/m2\n',H_annuelle);

fprintf('Temperature moyenne : %.2f C\n',mean(T_amb));

%% 7. Affichage des courbes

figure;

subplot(3,1,1)
stairs(t/86400,P_charge);
ylabel('P charge (kW)');
title('Profil annuel de consommation');
grid on;

subplot(3,1,2)
plot(t/86400,G);
ylabel('G (W/m2)');
title('Irradiance solaire annuelle');
grid on;

subplot(3,1,3)
plot(t/86400,T_amb);
hold on;
plot(t/86400,Tc);
ylabel('Temperature (C)');
xlabel('Temps (jours)');
legend('T ambiante','T cellule');
grid on;
%% Parametres de dimensionnement

PV_kWc = 10;
Bat_kWh = 71;
Bat_kW = 5;
GE_kW = 8;