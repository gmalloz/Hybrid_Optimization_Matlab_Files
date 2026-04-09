% Fixed Point Method for Power Flow with Heat Pump Loads
j = sqrt(-1);

% Data of the problem
r = 0.3; x = 0.2;
length_12 = 4; length_23 = 3; length_34 = 1;
length_45 = 2; length_56 = 5;

Sbase = 10e6; 
Vbase = 20e3;
Zbase = (Vbase^2)/Sbase;

z = r + j*x;

z_12 = (z*length_12)/Zbase;
z_23 = (z*length_23)/Zbase;
z_34 = (z*length_34)/Zbase;
z_45 = (z*length_45)/Zbase;
z_56 = (z*length_56)/Zbase;

y_12 = 1/z_12;
y_23 = 1/z_23;
y_34 = 1/z_34;
y_45 = 1/z_45;
y_56 = 1/z_56;

Y = [
    y_12    -y_12       0           0           0           0;
    -y_12  y_12+y_23   -y_23        0           0           0;
    0       -y_23       y_23+y_34  -y_34        0           0;
    0       0           -y_34       y_34+y_45  -y_45        0;
    0       0           0           -y_45      y_45+y_56   -y_56;
    0       0           0           0           -y_56       y_56];

% Fixed point method setup
Y_rr = Y(2:6,2:6);
Yr1 = Y(2:6,1);
V_1 = 1;


% Define power loads
P_load_2_kW = avg_HP_EB_kW ;
P_load_5_kW = avg_HP_elec_kWh ;
fprintf("Load at Node 2: %.2f kW\n", P_load_2_kW);
fprintf("Load at Node 5: %.2f kW\n", P_load_5_kW);


% Convert kW to per unit S (MVA) and make loads negative
S_load_2_pu = -P_load_2_kW ;
S_load_5_pu = -P_load_5_kW ;

% Complex power vector in pu
S = [S_load_2_pu, 0, 1 ,S_load_5_pu,2].'*1e6/Sbase;

N_iter = 100;
eps = 0.0005;

a = -inv(Y_rr)*Yr1*V_1;
B = inv(Y_rr);

V_iter = zeros(5,N_iter);
V_iter(:,1) = 1;

for ii = 2:N_iter
  D = diag(1./V_iter(:,ii-1));  
  V_iter(:,ii) = a + B*conj(D)*conj(S);
  if norm(V_iter(:,ii) - V_iter(:,ii-1),2) < eps
    break
  end
end

N_sol = ii;
V = [1, V_iter(:,N_sol).'].';

I_12_pu = (V(1) - V(2))/z_12;
S_12_pu = V(1)*conj(I_12_pu);
S_12 = S_12_pu*Sbase/(1e6);

P_loss_pu = real(S_12_pu + sum(S));
P_loss = real(P_loss_pu*Sbase/(1e6));

% plot voltage profile
figure;
V_abs = [1, abs(V_iter(:,N_sol)).'].';
plot(V_abs,'r--o')
ylim([0.95 1.1]);
set(gca, 'FontSize', 14);
xlabel('Node', 'fontsize', 14);
ylabel('|V|','fontsize' , 14);

fprintf('Powerflow: Hybrid NG Heat Pump & Electric Heat Pump\n\n');
title('Voltage Profile with Hybrid System Loads', 'FontSize' , 14);
fprintf('Substation power: %.4f + j%.4f MVA\n', real(S_12), imag(S_12));
fprintf('System losses: %.4f MW\n', P_loss);
disp('Voltage magnitude at all buses:');
disp(V_abs);


