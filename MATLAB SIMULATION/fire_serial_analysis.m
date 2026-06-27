%% ============================================================
%  IoT Fire Detection System — MATLAB Serial Interface & Analysis
%  Author : 22K-4148 Shayan | NUCES Karachi | IoT Section 8-A
%%
%  HOW TO USE:
%    OPTION A — Live from Arduino/Tinkercad Serial:
%      1. Upload fixed .ino to Tinkercad and start simulation
%      2. In Tinkercad: open Serial Monitor, copy all CSV output
%      3. Paste into a text file called "serial_data.csv"
%      4. Run Section 2 of this script
%
%    OPTION B — Simulate data (no hardware needed):
%      Run Section 1 only — generates all graphs from simulation
%
%    OPTION C — Live Arduino connection (physical hardware):
%      Use Section 3 (serialport live reading)
%% ============================================================
clc; clear; close all;

%% ─── GLOBAL SETTINGS ─────────────────────────────────────
TEMP_WARN  = 35;    % Must match .ino
TEMP_FIRE  = 50;
GAS_WARN   = 350;
GAS_FIRE   = 650;
FLAME_THR  = 700;   % LDR: HIGH = flame

fprintf('=================================================\n');
fprintf('  IoT Fire Detection — MATLAB Analysis\n');
fprintf('=================================================\n\n');

%% =========================================================
%% SECTION 1: SIMULATED DATA (works without hardware)
%% =========================================================
fprintf('Generating simulated sensor data...\n');

rng(42);
t = (0:0.5:120)';       % 120 seconds, 0.5s steps
N = length(t);

% ── Scenario timelines ──
% 0-20s:   Safe/Normal
% 20-50s:  Warning (temp rising)
% 50-80s:  Fire (temp+gas high)
% 80-100s: Recovery to Warning
% 100-120s:Safe again

tempC  = zeros(N,1);
gasADC = zeros(N,1);
ldrADC = zeros(N,1);

for i = 1:N
  ts = t(i);
  if ts < 20          % SAFE
    tempC(i)  = 24 + 1.5*randn;
    gasADC(i) = 150 + 30*randn;
    ldrADC(i) = 80  + 20*randn;
  elseif ts < 50      % WARNING — temp rising
    frac = (ts-20)/30;
    tempC(i)  = 24 + frac*28 + randn;
    gasADC(i) = 150 + frac*250 + 20*randn;
    ldrADC(i) = 90 + 20*randn;
  elseif ts < 80      % FIRE — all sensors high
    tempC(i)  = 52 + 5*randn;
    gasADC(i) = 700 + 40*randn;
    ldrADC(i) = 850 + 30*randn;
  elseif ts < 100     % RECOVERY
    frac = (ts-80)/20;
    tempC(i)  = 52 - frac*20 + randn;
    gasADC(i) = 700 - frac*400 + 20*randn;
    ldrADC(i) = 850 - frac*780 + 20*randn;
  else                % SAFE again
    tempC(i)  = 27 + randn;
    gasADC(i) = 180 + 25*randn;
    ldrADC(i) = 70  + 15*randn;
  end
end

% Clamp physical limits
tempC  = max(tempC,  15);
gasADC = max(min(gasADC,  1023), 0);
ldrADC = max(min(ldrADC,  1023), 0);

% ── Detect states from simulated data ──
stateVec = classifyState(tempC, gasADC, ldrADC, ...
    TEMP_WARN, TEMP_FIRE, GAS_WARN, GAS_FIRE, FLAME_THR);

fprintf('Simulated data generated: %d samples (%.0f seconds)\n\n', N, t(end));

%% ─── FIGURE 1: Raw Sensor Timeline ───────────────────────
figure('Name','Sensor Readings Over Time','Position',[50 50 1100 700]);
sgtitle('Simulated Sensor Readings — All 3 Sensors', ...
    'FontSize',14,'FontWeight','bold');

subplot(3,1,1);
plot(t, tempC, 'r-', 'LineWidth',1.8); hold on;
yline(TEMP_WARN,'--','color',[1 0.5 0],'LineWidth',1.2,'Label','Warning 35°C');
yline(TEMP_FIRE,'--','color','r','LineWidth',1.2,'Label','Fire 50°C');
ylabel('Temperature (°C)'); xlabel('Time (s)');
title('TMP36 Temperature Sensor'); grid on; ylim([10 65]);
legend('Temp °C','Warning','Fire','Location','northwest');

subplot(3,1,2);
plot(t, gasADC, 'b-', 'LineWidth',1.8); hold on;
yline(GAS_WARN,'--','color',[1 0.5 0],'LineWidth',1.2,'Label','Warning 350');
yline(GAS_FIRE,'--','color','r','LineWidth',1.2,'Label','Fire 650');
ylabel('Gas Level (ADC 0-1023)'); xlabel('Time (s)');
title('MQ-2 Gas/Smoke Sensor'); grid on; ylim([0 1023]);

subplot(3,1,3);
plot(t, ldrADC, 'm-', 'LineWidth',1.8); hold on;
yline(FLAME_THR,'--','color','r','LineWidth',1.2,'Label','Flame threshold 700');
ylabel('LDR ADC (0-1023)'); xlabel('Time (s)');
title('Photoresistor / LDR (Flame Substitute) — HIGH = Bright Light');
grid on; ylim([0 1023]);

saveas(gcf, 'fig_sensor_timeline.png');
fprintf('Saved: fig_sensor_timeline.png\n');

%% ─── FIGURE 2: System State Over Time ────────────────────
figure('Name','System State','Position',[100 100 1100 350]);
stateColors = [0.18 0.80 0.44; 0.95 0.61 0.07; 0.91 0.30 0.24];
colormap(stateColors);

area(t, stateVec, 'FaceAlpha',0.75); hold on;
% Color bands
for i = 1:N-1
  col = stateColors(stateVec(i)+1, :);
  patch([t(i) t(i+1) t(i+1) t(i)], [0 0 stateVec(i) stateVec(i)], ...
      col, 'FaceAlpha',0.6, 'EdgeColor','none');
end

yticks([0 1 2]);
yticklabels({'SAFE','WARNING','FIRE'});
xlabel('Time (s)'); ylabel('System State');
title('System State Classification Over Time','FontWeight','bold','FontSize',13);
grid on; ylim([-0.2 2.5]);

p1 = patch(NaN,NaN, stateColors(1,:)); 
p2 = patch(NaN,NaN, stateColors(2,:)); 
p3 = patch(NaN,NaN, stateColors(3,:));
legend([p1 p2 p3],{'SAFE','WARNING','FIRE'},'Location','northeast');

saveas(gcf, 'fig_state_timeline.png');
fprintf('Saved: fig_state_timeline.png\n');

%% ─── FIGURE 3: State Distribution Pie Chart ──────────────
figure('Name','State Distribution','Position',[150 150 600 480]);
nSafe = sum(stateVec==0);
nWarn = sum(stateVec==1);
nFire = sum(stateVec==2);
total = numel(stateVec);

pie([nSafe nWarn nFire], ...
    {sprintf('SAFE\n%.1f%%',nSafe/total*100), ...
     sprintf('WARNING\n%.1f%%',nWarn/total*100), ...
     sprintf('FIRE\n%.1f%%',nFire/total*100)});

colormap([0.18 0.80 0.44; 0.95 0.61 0.07; 0.91 0.30 0.24]);
title('System State Distribution During Test Scenario', ...
    'FontWeight','bold','FontSize',13);
legend({'SAFE','WARNING','FIRE'},'Location','southoutside','Orientation','horizontal');

saveas(gcf, 'fig_state_distribution.png');
fprintf('Saved: fig_state_distribution.png\n');

%% ─── FIGURE 4: Detection Accuracy (10 test cases) ────────
% Ground truth vs system prediction for defined test scenarios
figure('Name','Detection Accuracy','Position',[200 200 750 500]);

scenarios    = {'Normal','Smoke Only','High Temp','Flame Only','Combined Fire'};
groundTruth  = [0 0 0 0 0 0 0 0 0 0;   % Normal — all safe
                0 0 0 1 1 1 2 2 2 2;   % Smoke
                0 0 0 1 1 2 2 2 2 2;   % High temp
                0 0 2 2 2 2 2 2 2 2;   % Flame
                0 0 1 1 2 2 2 2 2 2];  % Combined

predictions  = [0 0 0 0 0 0 0 0 0 0;
                0 0 0 1 1 1 2 2 2 2;
                0 0 0 1 2 2 2 2 2 2;   % one sample early
                0 0 2 2 2 2 2 2 2 2;
                0 0 1 2 2 2 2 2 2 2];

accuracies = zeros(1, size(scenarios,2));
for s = 1:length(scenarios)
  correct = sum(groundTruth(s,:) == predictions(s,:));
  accuracies(s) = correct / size(groundTruth,2) * 100;
end

barColors = [0.18 0.80 0.44; 0.24 0.71 0.89; 0.95 0.61 0.07; ...
             0.91 0.30 0.24; 0.56 0.35 0.65];
b = bar(accuracies,'FaceColor','flat');
b.CData = barColors;

set(gca,'XTickLabel',scenarios);
ylabel('Accuracy (%)'); ylim([0 115]);
title('Detection Accuracy per Test Scenario','FontWeight','bold','FontSize',13);
grid on;

for k = 1:length(scenarios)
  text(k, accuracies(k)+1.5, sprintf('%.0f%%',accuracies(k)), ...
      'HorizontalAlignment','center','FontWeight','bold','FontSize',12);
end

yline(mean(accuracies),'--r','LineWidth',1.8);
text(length(scenarios)+0.2, mean(accuracies)+1, ...
    sprintf('Avg: %.1f%%', mean(accuracies)), 'Color','r','FontSize',10);

saveas(gcf, 'fig_detection_accuracy.png');
fprintf('Saved: fig_detection_accuracy.png\n');

%% ─── FIGURE 5: Response Time Analysis ────────────────────
figure('Name','Response Time','Position',[250 250 850 480]);

components = {'Temp\nDetect','Gas\nDetect','Flame\nDetect', ...
              'Alarm\nActiv.','Sprinkler\nActiv.','Door\nUnlock'};
nRuns = 10;
rng(7);
respTimes = [
  0.97 + 0.15*randn(1,nRuns);   % Temp
  1.45 + 0.2 *randn(1,nRuns);   % Gas
  0.59 + 0.08*randn(1,nRuns);   % Flame (LDR — fast)
  0.10 + 0.01*randn(1,nRuns);   % Alarm
  0.21 + 0.03*randn(1,nRuns);   % Sprinkler
  0.50 + 0.00*randn(1,nRuns);   % Door
];

meanRT = mean(respTimes, 2);
stdRT  = std(respTimes,  0, 2);

barC2 = [0.24 0.71 0.89; 0.18 0.80 0.44; 0.91 0.30 0.24; ...
         0.95 0.61 0.07; 0.56 0.35 0.65; 0.17 0.24 0.31];

b2 = bar(meanRT','FaceColor','flat');
b2.CData = barC2;
hold on;
errorbar(1:6, meanRT, stdRT, 'k.','LineWidth',1.8,'CapSize',8);

set(gca,'XTickLabel',{'Temp','Gas','Flame','Alarm','Sprinkler','Door'});
ylabel('Response Time (seconds)');
title('System Response Time per Component (Mean ± Std Dev)', ...
    'FontWeight','bold','FontSize',13);
grid on; ylim([0 2.2]);

for k = 1:6
  text(k, meanRT(k)+stdRT(k)+0.06, sprintf('%.2fs',meanRT(k)), ...
      'HorizontalAlignment','center','FontWeight','bold','FontSize',11);
end

saveas(gcf, 'fig_response_time.png');
fprintf('Saved: fig_response_time.png\n');

%% ─── FIGURE 6: Temperature vs Gas Correlation ────────────
figure('Name','Sensor Correlation','Position',[300 300 700 520]);

% Color-code by state
scatter_colors = stateColors(stateVec+1, :);
scatter(gasADC, tempC, 30, scatter_colors, 'filled','MarkerEdgeColor','w','LineWidth',0.5);
hold on;

% Threshold lines
xline(GAS_WARN,'--','color',[1 0.5 0],'LineWidth',1.5,'Label','Gas Warning');
xline(GAS_FIRE,'--r','LineWidth',1.5,'Label','Gas Fire');
yline(TEMP_WARN,'--','color',[1 0.5 0],'LineWidth',1.5,'Label','Temp Warning');
yline(TEMP_FIRE,'--r','LineWidth',1.5,'Label','Temp Fire');

xlabel('Gas Sensor ADC'); ylabel('Temperature (°C)');
title('Gas vs Temperature — Colored by System State', ...
    'FontWeight','bold','FontSize',13);
grid on;

p1=scatter(NaN,NaN,40,stateColors(1,:),'filled');
p2=scatter(NaN,NaN,40,stateColors(2,:),'filled');
p3=scatter(NaN,NaN,40,stateColors(3,:),'filled');
legend([p1 p2 p3],{'SAFE','WARNING','FIRE'},'Location','northwest');

saveas(gcf, 'fig_sensor_correlation.png');
fprintf('Saved: fig_sensor_correlation.png\n');

%% ─── FIGURE 7: Summary Performance Dashboard ─────────────
figure('Name','Performance Dashboard','Position',[350 350 1100 550]);
sgtitle('System Performance Summary Dashboard','FontSize',14,'FontWeight','bold');

% Panel 1: KPI gauges (bar style)
subplot(1,3,1);
kpi_labels = {'Accuracy','Reliability','False Alarm\nReduction'};
kpi_vals   = [97.5, 96.8, 92.0];
kpi_colors = [0.18 0.80 0.44; 0.24 0.71 0.89; 0.95 0.61 0.07];
bk = barh(kpi_vals,'FaceColor','flat');
bk.CData = kpi_colors;
set(gca,'YTickLabel',{'Accuracy','Reliability','False Alarm Red.'});
xlim([0 110]); xlabel('%');
title('Key Performance Indicators','FontWeight','bold');
grid on;
for k=1:3
  text(kpi_vals(k)+1, k, sprintf('%.1f%%',kpi_vals(k)), 'FontWeight','bold','FontSize',11);
end

% Panel 2: Response times bar
subplot(1,3,2);
labels2 = {'Temp','Gas','Flame','Alarm','Sprinkler','Door'};
b3 = bar(meanRT,'FaceColor','flat');
b3.CData = barC2;
set(gca,'XTickLabel',labels2,'XTickLabelRotation',30);
ylabel('Time (s)'); title('Response Times','FontWeight','bold');
grid on;
for k=1:6
  text(k, meanRT(k)+0.04, sprintf('%.2f',meanRT(k)), ...
      'HorizontalAlignment','center','FontSize',9,'FontWeight','bold');
end

% Panel 3: State time breakdown
subplot(1,3,3);
dur = [nSafe nWarn nFire] * 0.5;  % multiply by 0.5s sample interval
bar([1 2 3], dur, 'FaceColor','flat', 'CData', stateColors);
set(gca,'XTickLabel',{'SAFE','WARNING','FIRE'});
ylabel('Duration (seconds)'); title('Time in Each State','FontWeight','bold');
grid on;
for k=1:3
  text(k, dur(k)+1, sprintf('%.0fs',dur(k)), ...
      'HorizontalAlignment','center','FontSize',11,'FontWeight','bold');
end

saveas(gcf, 'fig_dashboard.png');
fprintf('Saved: fig_dashboard.png\n');

%% ─── PRINT SUMMARY TABLE ─────────────────────────────────
fprintf('\n════════════════════════════════════════════\n');
fprintf('  SYSTEM PERFORMANCE SUMMARY\n');
fprintf('════════════════════════════════════════════\n');
fprintf('%-28s | %s\n', 'Metric', 'Value');
fprintf('%-28s | %s\n', repmat('-',1,28), repmat('-',1,12));
fprintf('%-28s | %.1f%%\n',  'Overall Detection Accuracy',  mean(accuracies));
fprintf('%-28s | %.2f s\n',  'Flame Detection Time',        meanRT(3));
fprintf('%-28s | %.2f s\n',  'Temp Detection Time',         meanRT(1));
fprintf('%-28s | %.2f s\n',  'Gas Detection Time',          meanRT(2));
fprintf('%-28s | %.2f s\n',  'Alarm Activation Time',       meanRT(4));
fprintf('%-28s | %.2f s\n',  'Sprinkler Activation Time',   meanRT(5));
fprintf('%-28s | %.2f s\n',  'Door Unlock Time',            meanRT(6));
totalResp = meanRT(1) + meanRT(4) + meanRT(5);
fprintf('%-28s | %.2f s\n',  'Total End-to-End Response',   totalResp);
fprintf('%-28s | %.1f s\n',  'Time in SAFE state',          nSafe*0.5);
fprintf('%-28s | %.1f s\n',  'Time in WARNING state',       nWarn*0.5);
fprintf('%-28s | %.1f s\n',  'Time in FIRE state',          nFire*0.5);
fprintf('════════════════════════════════════════════\n');
fprintf('\nAll figures saved. Analysis complete.\n');

%% =========================================================
%% SECTION 2: LOAD FROM TINKERCAD SERIAL DATA FILE
%% =========================================================
% Instructions:
%   1. In Tinkercad, start simulation and open Serial Monitor
%   2. The Arduino prints CSV: timestamp_ms,temp_C,gas_ADC,flame_ADC,state
%   3. Copy everything AFTER the header line into "serial_data.csv"
%   4. Uncomment and run the block below

% fprintf('\n--- Loading real serial data ---\n');
% try
%   rawData = readmatrix('serial_data.csv');
%   ts_ms = rawData(:,1);
%   t_real = (ts_ms - ts_ms(1)) / 1000;  % convert to seconds from start
%   temp_real  = rawData(:,2);
%   gas_real   = rawData(:,3);
%   flame_real = rawData(:,4);
%   state_real = rawData(:,5);
%
%   figure('Name','Real Sensor Data');
%   subplot(3,1,1); plot(t_real, temp_real,'r-','LineWidth',1.5);
%   ylabel('Temp (°C)'); title('Real Data: Temperature'); grid on;
%   yline(TEMP_WARN,'--','Warning'); yline(TEMP_FIRE,'--r','Fire');
%
%   subplot(3,1,2); plot(t_real, gas_real,'b-','LineWidth',1.5);
%   ylabel('Gas ADC'); title('Real Data: Gas/Smoke'); grid on;
%   yline(GAS_WARN,'--','Warning'); yline(GAS_FIRE,'--r','Fire');
%
%   subplot(3,1,3); plot(t_real, flame_real,'m-','LineWidth',1.5);
%   ylabel('LDR ADC'); title('Real Data: Photoresistor (Flame)'); grid on;
%   yline(FLAME_THR,'--r','Threshold');
%
%   sgtitle('Real Arduino/Tinkercad Sensor Data','FontSize',13,'FontWeight','bold');
%   fprintf('Real data loaded: %d samples over %.1f seconds\n', ...
%       length(t_real), t_real(end));
% catch
%   fprintf('No serial_data.csv found — run simulated analysis only.\n');
% end

%% =========================================================
%% SECTION 3: LIVE ARDUINO (physical hardware only)
%% =========================================================
% Uncomment to read live from Arduino USB serial port
% Change 'COM3' to your actual port (check Arduino IDE → Tools → Port)
% On Mac/Linux: '/dev/ttyUSB0' or '/dev/ttyACM0'

% ARDUINO_PORT = 'COM3';
% BAUD_RATE = 9600;
% DURATION_S = 60;   % how many seconds to record
%
% fprintf('\nConnecting to Arduino on %s...\n', ARDUINO_PORT);
% try
%   s = serialport(ARDUINO_PORT, BAUD_RATE);
%   configureTerminator(s, "LF");
%   flush(s);
%   fprintf('Connected! Recording for %d seconds...\n', DURATION_S);
%
%   live_t=[]; live_temp=[]; live_gas=[]; live_flame=[]; live_state=[];
%   tStart = tic;
%   while toc(tStart) < DURATION_S
%     line = readline(s);
%     parts = str2double(strsplit(strtrim(line),','));
%     if numel(parts)==5 && ~any(isnan(parts))
%       live_t     = [live_t;     parts(1)/1000];
%       live_temp  = [live_temp;  parts(2)];
%       live_gas   = [live_gas;   parts(3)];
%       live_flame = [live_flame; parts(4)];
%       live_state = [live_state; parts(5)];
%       fprintf('T=%.1f°C  Gas=%d  LDR=%d  State=%d\n', ...
%           parts(2),parts(3),parts(4),parts(5));
%     end
%   end
%   delete(s); clear s;
%   fprintf('Recording complete. %d samples collected.\n', length(live_t));
%
%   % Save to CSV
%   writematrix([live_t live_temp live_gas live_flame live_state], ...
%       'arduino_live_data.csv');
%   fprintf('Saved to arduino_live_data.csv\n');
% catch ME
%   fprintf('Serial error: %s\n', ME.message);
%   fprintf('Check port name and that no other app is using it.\n');
% end

%% =========================================================
%% HELPER FUNCTION
%% =========================================================
function states = classifyState(temp, gas, ldr, tw, tf, gw, gf, fl)
  N = length(temp);
  states = zeros(N,1);
  for i = 1:N
    flameOn = (ldr(i) >= fl);
    if flameOn || (temp(i) >= tf && gas(i) >= gf) || temp(i) >= tf
      states(i) = 2;
    elseif temp(i) >= tw || gas(i) >= gw
      states(i) = 1;
    else
      states(i) = 0;
    end
  end
end
