% Boiler-Only Heating Model


% System Parameters
c_B = 0.2135 / 3412;             % Cost of boiler electricity ($/BTU)
U = 0.084; A = 10000;            % Heat loss parameters
T_indoor = 70;                   % Indoor temperature (°F)
Q_max = 12000;                 % Max BTU/hr per boiler unit
n_B = 5;                         % Number of boilers

% Preallocate Q 
Q_demand = zeros(n_hours, 1);

% Estimate COP for filtering (same as in hybrid model)
COP_a = 0.00008; COP_b = 0.138; COP_c = 1.5;
COP = COP_a * T_outdoor.^2 + COP_b * T_outdoor + COP_c;

% Compute hourly heat demand 
for t = 1:n_hours
    T = T_outdoor(t);
    Q_demand(t) = U * A * max(T_indoor - T, 0);  % in BTU/hr
end

% Apply same filtering as LP model 
valid_idx = (Q_demand > 0) & (COP > 0);
T_outdoor = T_outdoor(valid_idx);
Q_demand = Q_demand(valid_idx);
COP = COP(valid_idx);
n_hours = length(Q_demand);

% Set boiler constraints
q_B = min(Q_demand, n_B * Q_B_max);

% Calc cost
q_B_kWh = q_B / 3412;    % Convert to kWh
total_energy_kWh = sum(q_B_kWh);
total_cost = total_energy_kWh * (c_B * 3412);   % revert cost back to $/kWh

% Calc average power usage (kW) - will be used for node analysis
avg_B_kW = total_energy_kWh / n_hours;

% Output Results
fprintf('Total Heating Seson Electric Cost  : $%.2f\n', total_cost);
fprintf('Average Boiler Power Usage         : %.2f kW\n', avg_B_kW);
fprintf('Average Hourly Heating Cost        : $%.2f \n\n', total_cost/n_hours)
fprintf('See BoilerOnlyDispatchResults.xlsx file for hourly results');

% Save results
results_table = table((1:n_hours)', T_outdoor, Q_demand, q_B, q_B_kWh, ...
    'VariableNames', {'Hour', 'Outdoor_Temp_F', 'Heat_Demand_BTUhr', 'Boiler_Output_BTUhr', 'Boiler_Output_kWh'});

writetable(results_table, 'BoilerOnlyDispatchResults.xlsx');
open('BoilerOnlyDispatchResults.xlsx');