% Hybrid Heat Pump and Electric Boiler - Optimal Switching Temperature to Minimize Cost
% Grace Mallozzi & Cemre Sonmez — EC500 Final Project
run('Hybrid_HP_EB.m') %Commercial Building 1
fprintf('\n\n------Building 2: All EB System------\n')
run('Only_Electric_Boiler.m') %Commercial Building 2
fprintf('\n\n------Building 3: Hybrid HP and NG Boiler System------\n')
run('Hybrid_HP_NGB.m') %Commercial Building 3
fprintf('\n\n------Power Flow Problem 1: Building 2 and Building 3 ------\n')
run('PowerFlow1.m') %Scenario 1 : Uses Hypothetical power flow set up(From HW2) and Building 2 as node 2 and Building 3 as node 5
fprintf('------Power Flow Problem 2: Building 1 and Building 3 ------\n')
run('PowerFlow2.m') %Scenario 1 : Uses Hypothetical  power flow set up(From HW2) and Building 1 as node 2 and Building 3 as node 5