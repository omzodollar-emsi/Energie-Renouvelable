clc;

%% 1. Parametres

N = 8760;
dt = 1; % heure

%% 2. Recuperation des resultats

PV_DC  = out.log_PV_DC.Data;
PV_Bus = out.log_PV_Bus.Data;

Bat_DC  = out.log_Bat_DC.Data;
Bat_Bus = out.log_Bat_Bus.Data;

SOC = out.log_SOC.Data;

GE_AC = out.log_GE_AC.Data;
GE_DC = out.log_GE_DC.Data;

Etat_GE = out.log_Etat_GE.Data;
Fuel = out.log_Fuel.Data;

P_servie = out.log_P_servie.Data;
P_non_servie = out.log_P_non_servie.Data;
P_surplus = out.log_P_surplus.Data;

%% 3. Conservation des 8760 heures

% Verification du pas horaire
assert(isequal(out.log_PV_DC.Time(1:N), ...
    (0:N-1)'*3600));

PV_DC = PV_DC(1:N);
PV_Bus = PV_Bus(1:N);

Bat_DC = Bat_DC(1:N);
Bat_Bus = Bat_Bus(1:N);

GE_AC = GE_AC(1:N);
GE_DC = GE_DC(1:N);

Etat_GE = Etat_GE(1:N);
Fuel = Fuel(1:N);

P_servie = P_servie(1:N);
P_non_servie = P_non_servie(1:N);
P_surplus = P_surplus(1:N);

% Suppression des residus numeriques
P_non_servie(abs(P_non_servie)<1e-9) = 0;

%% 4. Bilan energetique annuel

E_PV_DC = sum(PV_DC)*dt;
E_PV_Bus = sum(PV_Bus)*dt;

E_GE_AC = sum(GE_AC)*dt;
E_GE_DC = sum(GE_DC)*dt;

E_charge = sum(P_charge)*dt;
E_servie = sum(P_servie)*dt;
E_non_servie = sum(P_non_servie)*dt;
E_surplus = sum(P_surplus)*dt;

%% 5. Batterie

E_Bat_charge = sum(max(-Bat_DC,0))*dt;
E_Bat_decharge = sum(max(Bat_DC,0))*dt;

SOC_min = min(SOC(:))*100;
SOC_max = max(SOC(:))*100;
SOC_moy = mean(SOC(1:N))*100;
SOC_final = SOC(end)*100;

%% 6. Groupe electrogene

Heures_GE = sum(Etat_GE>0.5)*dt;

% Fuel suppose exprime en L/h
Fuel_annuel = sum(Fuel)*dt;

Nb_demarrages = sum(diff([0; ...
    double(Etat_GE(:)>0.5)])==1);

%% 7. Indicateurs de performance

LPSP = E_non_servie/E_charge*100;

Taux_service = E_servie/E_charge*100;

Part_PV = E_PV_Bus/(E_PV_Bus+E_GE_DC)*100;

Rendement_MPPT = E_PV_Bus/E_PV_DC*100;

Rendement_RED = E_GE_DC/E_GE_AC*100;

%% 8. Bilan de puissance du bus DC

Erreur_bilan = E_PV_Bus + E_GE_DC ...
    + sum(Bat_Bus)*dt ...
    - E_servie - E_surplus;

%% 9. Tableau des resultats

Indicateur = [
    "Production PV DC (kWh)"
    "Production PV Bus (kWh)"
    "Production GE AC (kWh)"
    "Production GE DC (kWh)"
    "Energie demandee (kWh)"
    "Energie servie (kWh)"
    "Energie non servie (kWh)"
    "Energie excedentaire (kWh)"
    "Energie charge batterie (kWh)"
    "Energie decharge batterie (kWh)"
    "SOC minimal (%)"
    "SOC maximal (%)"
    "SOC moyen (%)"
    "SOC final (%)"
    "Heures fonctionnement GE (h)"
    "Consommation diesel (L)"
    "Nombre demarrages GE"
    "LPSP (%)"
    "Taux de service (%)"
    "Part PV de la production (%)"
    "Rendement MPPT (%)"
    "Rendement redresseur (%)"
    "Erreur bilan DC (kWh)"
];

Valeur = [
    E_PV_DC
    E_PV_Bus
    E_GE_AC
    E_GE_DC
    E_charge
    E_servie
    E_non_servie
    E_surplus
    E_Bat_charge
    E_Bat_decharge
    SOC_min
    SOC_max
    SOC_moy
    SOC_final
    Heures_GE
    Fuel_annuel
    Nb_demarrages
    LPSP
    Taux_service
    Part_PV
    Rendement_MPPT
    Rendement_RED
    Erreur_bilan
];

Resultats_KPI = table(Indicateur,Valeur);

disp(Resultats_KPI);

%% 10. Exportation Excel

writetable(Resultats_KPI,'Resultats_KPI_Annuel.xlsx');