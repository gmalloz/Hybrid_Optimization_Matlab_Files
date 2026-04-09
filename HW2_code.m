j = sqrt(-1);

%% Data of the problem

% parameters of the lines [Ohm/kmn]
r = 0.3;
x = 0.2;

% length of the lines [km]
length_12 = 4;
length_23 = 3;
length_34 = 1;
length_45 = 2;
length_56 = 5;


% Bases for the per unit normalization
Sbase = 10e6; 
Vbase = 20e3;
Zbase = (Vbase^2)/Sbase;


%% Compute impedances and admittances of the lines

% Impendace per km
z = r + j*x;

% Impedances in pu 
% recall actual impendace is z*length_ij. Then, z_ij = (z*length_ij)/Zbase.
z_12 = (z*length_12)/Zbase;
z_23 = (z*length_23)/Zbase;
z_34 = (z*length_34)/Zbase;
z_45 = (z*length_45)/Zbase;
z_56 = (z*length_56)/Zbase;

% Admittances in pu
y_12 = 1/z_12;
y_23 = 1/z_23;
y_34 = 1/z_34;
y_45 = 1/z_45;
y_56 = 1/z_56;


%% Compute admittance matrix

Y = [
    y_12    -y_12       0           0           0           0;
    -y_12  y_12+y_23   -y_23        0           0           0;
    0       -y_23       y_23+y_34  -y_34        0           0;
    0       0           -y_34       y_34+y_45  -y_45        0;
    0       0           0           -y_45      y_45+y_56   -y_56;
    0       0           0           0           -y_56       y_56];


%% Fixed point method

% prepare data
Y_rr = Y(2:6,2:6);
Yr1 = Y(2:6,1);
V_1 = 1;
S = [-(5-j), 0, 10, -(1-j*3),10].'*1e6/Sbase;

% maximum number of iterations
N_iter = 100;

% accuracy 
eps = 0.0005;

% pre-compute some data
a = -inv(Y_rr)*Yr1*V_1;
B = inv(Y_rr);

% prepara matrix to store data
V_iter = zeros(5,N_iter);

% initial value
V_iter(:,1) = 1;

% algorithm
for ii = 2:N_iter

  D = diag(1./V_iter(:,ii-1));  
  V_iter(:,ii) = a + B*conj(D)*conj(S);
  if norm(V_iter(:,ii) - V_iter(:,ii-1),2) < eps
    break
  end
 
end

N_sol = ii;

% voltage profile 
V = [1, V_iter(:,N_sol).'].';

% compute power at substation in pu
I_12_pu = (V(1) - V(2))/z_12;
S_12_pu = V(1)*conj(I_12_pu);

% compute power at substation in MVA
S_12 = S_12_pu*Sbase/(1e6);

% compute power losses in the system
P_loss_pu = real(S_12_pu + sum(S));
P_loss = real(P_loss_pu*Sbase/(1e6));

% plot voltage profile
V_abs = [1, abs(V_iter(:,N_sol)).'].';
plot(V_abs,'r--o')
ylim([0.9 1.15]);
xlabel('node index');
ylabel('|V|');


