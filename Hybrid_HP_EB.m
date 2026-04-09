
clc; clear; close all;

% Load temperature data & avoid any missing values in data set 
% Data retrieved from Logan Airport via Professor Michael Gevelber (Used colder months for temps 10-55 degrees) 
T_outdoor = readtable('BostonWeatherDataEC500.xlsx').tmpf;
T_outdoor = fillmissing(T_outdoor, 'linear');
n_hours = length(T_outdoor);

% Heat Demand Parameters (Demand of building calculated based on temperature) 

p_HP = 0.2135 / 3412;    % Cost of Electricity in $ / kWh - converted to $ / BTU
p_B = 0.2135 / 3412;      %Conversion kwH to BTU : 1 BTU = 1/3412 kWh
U = 0.084;                % BTU/hr·ft²·°F
A = 10000;                % ft² of the Building Envelope - typical commercial building
T_indoor = 70;            % Indoor Temperature (°F)
Q_HP_max = 12000; 
Q_B_max = 12000;          % BTU/hr (max capacity) for each appliance 
n_HP = 4; n_B = 5;        % Number of HPs and Boilers in building

% COP model coefficients - specific to heat pump - generally COP of heat pumps increase with outdoor temp

COP_a = 0.00008; COP_b = 0.138; COP_c = 1.5;

% Installation cost info
capex_HP = 13000 ;   % typical installation cost for HP ($)
lifetime_yrs_hp = 20; %typical lifetime
hr_per_yr = 8760; 
capex_HP_hr = capex_HP * n_HP / (lifetime_yrs_hp * hr_per_yr); %installation costs as an hourly value

% Iterate through possible switch temperatures
T_switch_range = 20:40;

%Initialize variables that will store the optimal LP solution for each
%iteration of the LP 
opt_cost = inf;
opt_T_switch = NaN;
opt_q_HP = []; opt_q_B = [];
opt_COP = []; opt_Q_demand = []; opt_T_out = [];




    % Filter valid entries - we need this or else Aeq and Beq are not
    % always the same and LP will not work
for T_switch_opt = T_switch_range

    COP = zeros(n_hours, 1);
    Q_demand = zeros(n_hours, 1);
    n_HP_running = zeros(n_hours,1);
    n_B_running = zeros(n_hours,1);
    cost = zeros(n_hours);
  

    % Calculate COP and demand, iterating for each outside temperature
    for t = 1:n_hours
        T = T_outdoor(t);
        COP(t) = COP_a*T^2 + COP_b*T + COP_c;
        Q_demand(t) = U * A * max(T_indoor - T, 0);
    end

    valid_idx = Q_demand > 0 & COP > 0;
    if sum(valid_idx) == 0
        continue;
    end

    Q_demand = Q_demand(valid_idx);
    T_out = T_outdoor(valid_idx);
    COP = COP(valid_idx);
    n_HP_running = n_HP_running(valid_idx);
    n_B_running = n_B_running(valid_idx);
    cost = cost(valid_idx);
    n = length(Q_demand); % Number of valid hours

    % LP setup
    f = zeros(2*n,1);            % Cost vector: [q_HP; q_B]
    Aeq = zeros(n, 2*n);         % Demand equality
    beq = Q_demand;
    lb = zeros(2*n,1);           % Lower bounds (≥ 0)
    ub = zeros(2*n,1);           % Upper bounds (capacity limits)

    for t = 1:n
        % Objective cost function (total cost per BTU)
        f(t) = (p_HP / COP(t)) ;     % Heat Pump
        f(n + t) = p_B ;            % Boiler

        % Demand constraint 
        Aeq(t, t) = 1;
        Aeq(t, n + t) = 1;

        % Capacity limits
        if T_out(t) < T_switch_opt
            ub(t) = 0;  % HP off
        else
            ub(t) = n_HP * Q_HP_max;
        end
        ub(n + t) = n_B * Q_B_max;
    end

    % Solve LP
    opts = optimoptions('linprog','Display','none');
    [x, fval, exitflag] = linprog(f, [], [], Aeq, beq, lb, ub, opts);

    % Store best solution 
    if exitflag == 1 && fval < opt_cost
        opt_cost = fval;
        opt_T_switch = T_switch_opt;
        opt_q_HP = x(1:n);
        opt_q_B = x(n+1:end);

        %gather results for each hour
        hrly_Q_demand = Q_demand;
        hrly_T_out = T_out;
        hrly_n_HP_running = ceil(opt_q_HP/Q_HP_max);
        hrly_n_B_running = ceil(opt_q_B/Q_B_max);
        hrly_cost = (opt_q_HP ./ COP) * p_HP + opt_q_B * p_B; %only operational costs (excludes installation)

        
    end

end

%Average hourly usage of the system 
%(operational only)-From LP
opt_cost_opp = opt_cost / n;
% (including capex)
opt_cost_hourly = opt_cost_opp  + capex_HP_hr;


%Calc total cost for the heating season (including capex - assuming each appliance will be paid off over the span of the entire lifetime)
opt_cost_cap = opt_cost + capex_HP_hr * n;

% Average hourly electricity usage (in BTU)
avg_HP_elec_BTUs = mean(opt_q_HP ./ COP);   % HP heat output / COP
avg_B_elec_BTUs  = mean(opt_q_B);           % Boiler is 1:1 electricity-to-heat

% Convert to kWh
avg_HP_elec_kWh = avg_HP_elec_BTUs / 3412;
avg_B_elec_kWh  = avg_B_elec_BTUs / 3412;

% Total average system load
avg_HP_EB_kW = avg_HP_elec_kWh + avg_B_elec_kWh;


% Output results
fprintf('------Building 1: Hybrid HP and Electric Boiler System------\n')
fprintf('Optimal Switching Temperature               : %.2f °F\n', opt_T_switch);
fprintf('Average Hourly Cost (Including capex)       : $%.2f\n', opt_cost_hourly);
fprintf('Average Hourly Cost (Only operating costs)  : $%.2f\n\n', opt_cost_opp);
fprintf('Minimized Heating Cost: $%.2f\n', opt_cost);
fprintf('Minimized Heating Cost Including Capex: $%.2f\n\n', opt_cost_cap);
fprintf('Average Heat Pump Electric Usage    : %.2f kW\n', avg_HP_elec_kWh);
fprintf('Average Electric Boiler Usage       : %.2f kW\n', avg_B_elec_kWh);
fprintf('Average Total Electricity Usage     : %.2f kW\n\n', avg_HP_EB_kW);
fprintf('See HybridDispatchResults1.xlsx file for hourly results');

% Plot results (for optimal switch)
figure;
scatter(hrly_T_out, opt_q_HP, 40, 'b', 'filled', 'DisplayName', 'Heat Pump'); hold on;
scatter(hrly_T_out, opt_q_B, 40, 'r', 'filled', 'DisplayName', 'Boiler');
xline(opt_T_switch, '--k', sprintf('T_{switch} = %.1f°F', opt_T_switch), 'LabelOrientation','horizontal');
xlabel('Outdoor Temp (°F)'); ylabel('Output (BTU/hr)');
title('Appliance Usage: Hybrid Electric Boiler & Heat Pump System');
set(gca, 'FontSize', 14);
legend; grid on;

figure;
% Heat pump and boiler usage as scatter points
yyaxis left
scatter(1:length(opt_q_HP), opt_q_HP, 25, 'b', 'filled', 'DisplayName', 'Heat Pump Usage'); hold on;
scatter(1:length(opt_q_B), opt_q_B, 25, 'r', 'filled', 'DisplayName', 'Boiler Usage');
ylabel('Heat Output (BTU/hr)');

% Outdoor temperature as a dashed line (for reference)
yyaxis right
scatter(1:length(hrly_T_out), hrly_T_out, 15, 'k', 'filled', 'DisplayName', 'Outdoor Temp');
set(gca, 'FontSize', 14);
ylabel('Outdoor Temperature (°F)','FontSize', 14);

xlabel('Time Over Heating Season: November to March (Hours)','FontSize', 14);
title('Hourly Heat Pump and Boiler Usage vs. Outdoor Temperature','FontSize', 14);
legend('Location', 'best');
grid on;


% Save hourly results to table - Check this out!!!!
results_table = table((1:length(hrly_T_out))', hrly_T_out, hrly_Q_demand, opt_q_HP, opt_q_B, hrly_n_HP_running, hrly_n_B_running, hrly_cost, ...
    'VariableNames', {'Hour', 'Outdoor_Temp_F', 'Heat_Demand_BTUhr', 'HeatPump_Output_BTUhr', 'Boiler_Output_BTUhr' , 'HP_Running' , 'Boiler_Running','Hourly Cost'});

writetable(results_table, 'HybridDispatchResults1.xlsx');
open("HybridDispatchResults1.xlsx");


figure;

% Plot hourly operational cost (line)
yyaxis left
h1 = plot(1:length(hrly_cost), hrly_cost, 'k-', 'LineWidth', 1.5);
set(gca, 'FontSize', 14);
ylabel('Hourly Cost ($)');
ylim([0, max(hrly_cost)*1.1]);

% Plot number of running HPs and Boilers (as dots)
yyaxis right
hold on;
h2 = scatter(1:length(hrly_n_HP_running), hrly_n_HP_running, 20, 'b', 'filled');
h3 = scatter(1:length(hrly_n_B_running), hrly_n_B_running, 20, 'r', 'filled');
set(gca, 'FontSize', 14);
ylabel('Number of Units Running');
ylim([0, max(max(hrly_n_HP_running), max(hrly_n_B_running)) + 1]);

xlabel('Time Over Heating Season: November to March (Hours)');
title('Hourly Operational Cost and Unit Usage Over Heating Season');

% Explicitly assign legend labels using handles
legend([h1, h2, h3], {'Hourly Cost', '# HPs Running', '# Electric Boilers Running'}, 'Location', 'best');
grid on;
