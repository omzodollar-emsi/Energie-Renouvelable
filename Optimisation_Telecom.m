clc;

%% 1. Modele et parametres

modele = 'ENRA2DC';

N = 8760;
Ts = 3600;

PV_list = [8 10 12];
Bat_list = [50 71 90];
GE_list = [6 8 10];

Pbat_max = 5;

E_demande = sum(P_charge);

%% 2. Repetition des donnees sur 3 ans

% Les deux premieres annees servent a reduire
% l'influence du SOC initial

Nb_annees = 3;

t_long = (0:N*Nb_annees-1)'*Ts;

Charge_Long = timeseries( ...
    repmat(P_charge(:),Nb_annees,1),t_long);

Irradiance_Long = timeseries( ...
    repmat(G(:),Nb_annees,1),t_long);

Temperature_Long = timeseries( ...
    repmat(Tc(:),Nb_annees,1),t_long);

%% 3. Tableau des resultats

Resultats = [];
k = 0;

Total = length(PV_list)* ...
        length(Bat_list)*length(GE_list);

%% 4. Boucles d'optimisation

for pv = PV_list

    for bat = Bat_list

        for ge = GE_list

            k = k + 1;

            fprintf('\nSimulation %d/%d\n',k,Total);

            fprintf('PV=%g kWc | Bat=%g kWh | GE=%g kW\n',...
                pv,bat,ge);

            %% Parametres de simulation

            simIn = Simulink.SimulationInput(modele);

            simIn = simIn.setVariable('PV_kWc',pv);
            simIn = simIn.setVariable('Bat_kWh',bat);
            simIn = simIn.setVariable('Bat_kW',Pbat_max);
            simIn = simIn.setVariable('GE_kW',ge);

            simIn = simIn.setVariable( ...
                'Charge_Telecom',Charge_Long);

            simIn = simIn.setVariable( ...
                'Irradiance_PV',Irradiance_Long);

            simIn = simIn.setVariable( ...
                'Temperature_PV',Temperature_Long);

            simIn = simIn.setModelParameter( ...
                'StopTime',num2str(N*Nb_annees*Ts));

            %% Simulation

            simOut = sim(simIn);

            %% Extraction de la derniere annee

            t_eval = ((Nb_annees-1)*N: ...
                Nb_annees*N-1)'*Ts;

            PV = lire_signal(simOut,'log_PV_Bus',t_eval);

            GE = lire_signal(simOut,'log_GE_DC',t_eval);

            Etat = lire_signal(simOut,'log_Etat_GE',t_eval);

            Diesel = lire_signal(simOut,'log_Fuel',t_eval);

            PNS = lire_signal(simOut, ...
                'log_P_non_servie',t_eval);

            Surplus = lire_signal(simOut, ...
                'log_P_surplus',t_eval);

            SOC = lire_signal(simOut,'log_SOC', ...
                [t_eval; Nb_annees*N*Ts]);

            %% Calcul des KPI

            PNS(abs(PNS)<1e-9) = 0;

            E_PV = sum(PV);
            E_GE = sum(GE);

            Fuel_annuel = sum(Diesel);

            Heures_GE = sum(Etat>0.5);

            E_non_servie = sum(PNS);

            E_surplus = sum(Surplus);

            LPSP = 100*E_non_servie/E_demande;

            Part_PV = 100*E_PV/(E_PV+E_GE);

            SOC_min = 100*min(SOC);
            SOC_max = 100*max(SOC);

            SOC_debut = 100*SOC(1);
            SOC_fin = 100*SOC(end);

            Delta_SOC = abs(SOC_fin-SOC_debut);

            %% Enregistrement

            Resultats(k,:) = [ ...
                pv,bat,ge, ...
                E_PV,E_GE, ...
                Fuel_annuel,Heures_GE, ...
                E_non_servie,LPSP, ...
                E_surplus,Part_PV, ...
                SOC_min,SOC_max,Delta_SOC];

            clear simOut;

        end
    end
end

%% 5. Tableau final

T_Optim = array2table(Resultats, ...
    'VariableNames',{ ...
    'PV_kWc', ...
    'Bat_kWh', ...
    'GE_kW', ...
    'E_PV_kWh', ...
    'E_GE_kWh', ...
    'Fuel_L', ...
    'Heures_GE', ...
    'E_non_servie_kWh', ...
    'LPSP_pct', ...
    'Surplus_kWh', ...
    'Part_PV_pct', ...
    'SOC_min_pct', ...
    'SOC_max_pct', ...
    'Delta_SOC_pct'});

%% 6. Configurations admissibles

Tol_SOC = 1; % Point de pourcentage

Admissible = ...
    T_Optim.LPSP_pct <= 1e-8 & ...
    T_Optim.SOC_min_pct >= 20-1e-8 & ...
    T_Optim.SOC_max_pct <= 95+1e-8 & ...
    T_Optim.Delta_SOC_pct <= Tol_SOC;

T_Optim.Admissible = Admissible;

T_Valide = T_Optim(Admissible,:);

%% 7. Classement par consommation diesel

T_Valide = sortrows(T_Valide,'Fuel_L');

disp('Toutes les configurations :');
disp(T_Optim);

disp('Configurations admissibles :');
disp(T_Valide);

if ~isempty(T_Valide)

    disp('Configuration consommant le moins de diesel :');
    disp(T_Valide(1,:));

else

    disp('Aucune configuration admissible.');

end

%% 8. Export Excel

writetable(T_Optim,'Optimisation_Telecom.xlsx', ...
    'Sheet','Toutes_configurations');

writetable(T_Valide,'Optimisation_Telecom.xlsx', ...
    'Sheet','Configurations_valides');

%% Fonction locale de lecture des resultats

function y = lire_signal(simOut,nom,t_requis)

    signal = simOut.get(nom);

    temps = signal.Time(:);
    donnees = signal.Data(:);

    [ok,idx] = ismember(t_requis,temps);

    assert(all(ok), ...
        ['Echantillons manquants : ',nom]);

    y = donnees(idx);

end