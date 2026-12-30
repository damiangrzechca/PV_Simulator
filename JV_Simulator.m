% PV J-V Simulator v3.0
% Region-Aware LES Soft-Fault Simulator (DDM): generates healthy and soft-fault J-V curves
% and conventional J-V metrics (GUI). Accompanies the article:
%   Ez-Zahiri, F.; Grzechca, D.; Feng, Y.; Chruszczyk, Ł. "Region-Aware Local Electrical
%   Signatures for Multiclass Soft-Fault Identification in Solar Cells." Sensors 2026, 26, [ARTICLE DOI].
% Software v3.0: Zenodo DOI 10.5281/zenodo.25805782 (all versions: 10.5281/zenodo.25747690)
%   Repository: https://github.com/damiangrzechca/PV_Simulator
%
% History: the original version was created by Yuquan Feng as a student project ("Fault Classification
%   in Perovskite Solar Cells Using AI Methods in MATLAB") under the supervision of Damian Grzechca;
%   subsequent corrections were introduced by Fatima Ez-Zahiri; the final version, including the
%   functional changes, was prepared by Damian Grzechca.
%
% Copyright 2026 F. Ez-Zahiri, D. Grzechca, Y. Feng, Ł. Chruszczyk,
% Faculty of Automatic Control, Electronics and Computer Science,
% Silesian University of Technology. Contact: dgrzechca@polsl.pl
% Licensed under the Apache License, Version 2.0 (see LICENSE and NOTICE).
% If you modify this file, keep this header and add: % Modified by <name>, <date>: <what changed>
%
% Usage: run JV_Simulator in MATLAB (R2020a or newer; boxchart is required).
% Notes: - Used in the study: DDM. SDM and DDM both apply the thickness and mobility
%          dependencies (Eqs. 8-9 of the article); SDM is therefore not a pure single-diode model.
%        - Table labels Jph and Vref are model inputs, not Jsc and Voc of the simulated curve.
%        - TDM is experimental and was not used in the article.
%        - The random seed is fixed (rng(42)) inside recomputeMetrics.

clear; clc; close all;

%% ================= Battery Types and Nominal Values =================

nominalTDM.names = { ...
    'Jph','J01','J02','J03','n1','n2','n3','Rs','Rsh'};

nominalTDM.values = [ ...
    23e-3, 1e-12, 1e-9, 1e-6, 1.2, 2.0, 3.0, 3.0, 2000];


batteryTypes = { ...
    'Nominal set 1', ...
    'Nominal set 2', ...
    'Nominal set 3', ...
    'Nominal set 4'};

nominalByBattery = containers.Map( ...
batteryTypes, { ...
[0.023,1.1,1.3,0.5,500,500e-9,50e-9,70e-9,15,10], ...
[0.022,1.1,1.4,0.6,500,500e-9,50e-9,70e-9,15,10], ...
[0.024,0.6,1.3,0.4,800,500e-9,50e-9,70e-9,10,5], ...
[0.023,0.6,1.3,0.45,800,500e-9,50e-9,70e-9,10,5]});
%% ================= Main GUI =================
% Window size follows the screen: about 900 x 470 px, centred and fully visible.
screenSize = get(0,'ScreenSize');
figW = min(900, round(0.9*screenSize(3)));
figH = min(470, round(0.8*screenSize(4)));
figX = max(1, round((screenSize(3)-figW)/2));
figY = max(30, min(round((screenSize(4)-figH)/2), screenSize(4)-figH-90));

figMain = figure('Name','PV J-V Simulator v3.0', ...
    'Units','pixels', ...
    'Position',[figX figY figW figH], ...
    'Color','w', ...
    'Resize','on');

% All controls below are created in pixel units and positioned by autoLayout.
mkLabel = @(str,tag) uicontrol(figMain,'Style','text','String',str, ...
    'Units','pixels','Tag',tag,'FontSize',10,'FontWeight','bold', ...
    'BackgroundColor','w','HorizontalAlignment','right');

titleText = uicontrol(figMain,'Style','text', ...
    'String','PV: Nominal set 1 | Model: DDM','Units','pixels','Tag','titleText', ...
    'FontSize',11,'FontWeight','bold','BackgroundColor','w', ...
    'HorizontalAlignment','left');

%% ================= Selection Panel (row 1) =================
mkLabel('PV Type:','lblPV');
popupBattery = uicontrol(figMain,'Style','popupmenu', ...
    'String',batteryTypes,'Units','pixels','Tag','popPV','FontSize',10);

mkLabel('Model:','lblModel');
popupModel = uicontrol(figMain,'Style','popupmenu', ...
    'String',{'SDM','DDM','TDM'},'Units','pixels','Tag','popModel','FontSize',10);

applyBtn = uicontrol(figMain,'Style','pushbutton', ...
    'String','Apply Selection','Units','pixels','Tag','applyBtn', ...
    'FontSize',10,'FontWeight','bold');

%% ================= TOLERANCE AND RANGE POPUPS (row 2) =================
% Each ALL button sits right after the fields it controls:
%   tol -> Healthy column, Lower min/max -> Lower column, Higher min/max -> Higher column.
mkLabel('Default tol %:','lblTol');
tolValues = 0.01:0.01:0.9;
tolStrings = arrayfun(@(x) num2str(x,'%.2f'), tolValues, 'UniformOutput', false);
tolPopup = uicontrol(figMain,'Style','popupmenu','String',tolStrings, ...
    'Units','pixels','Tag','popTol','FontSize',10,'Callback',@setDefaultTol);

mkLabel('Lower min','lblLowerMin');
lowerMinValues = 0.1:0.05:0.9;
lowerMinStrings = arrayfun(@(x) num2str(x,'%.2f'), lowerMinValues,'UniformOutput',false);
lowerMinPopup = uicontrol(figMain,'Style','popupmenu','String',lowerMinStrings, ...
    'Units','pixels','Tag','popLowerMin','FontSize',10,'UserData',lowerMinValues,'Callback',@setLowerMin);

mkLabel('Lower max','lblLowerMax');
lowerMaxValues = [0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.92 0.95 0.97 0.98 0.99];
lowerMaxStrings = arrayfun(@(x) num2str(x,'%.2f'), lowerMaxValues,'UniformOutput',false);
lowerMaxPopup = uicontrol(figMain,'Style','popupmenu','String',lowerMaxStrings, ...
    'Units','pixels','Tag','popLowerMax','FontSize',10,'UserData',lowerMaxValues,'Callback',@setLowerMax);

mkLabel('Higher min','lblHigherMin');
higherMinValues = [1.01 1.02 1.03 1.05 1.08 1.1 1.15 1.2 1.25 1.3 1.35 1.4 1.45 1.5];
higherMinStrings = arrayfun(@(x) num2str(x,'%.2f'), higherMinValues,'UniformOutput',false);
higherMinPopup = uicontrol(figMain,'Style','popupmenu','String',higherMinStrings, ...
    'Units','pixels','Tag','popHigherMin','FontSize',10,'UserData',higherMinValues,'Callback',@setHigherMin);

mkLabel('Higher max','lblHigherMax');
higherMaxValues = 1.05:0.05:3.0;
higherMaxStrings = arrayfun(@(x) num2str(x,'%.2f'), higherMaxValues,'UniformOutput',false);
higherMaxPopup = uicontrol(figMain,'Style','popupmenu','String',higherMaxStrings, ...
    'Units','pixels','Tag','popHigherMax','FontSize',10,'UserData',higherMaxValues,'Callback',@setHigherMax);

mkLabel('Num Sims:','lblNumSim');
numSimPopup = uicontrol(figMain,'Style','popupmenu', ...
    'String',{'100','200','300','500','1000','2000'}, ...
    'Units','pixels','Tag','popNumSim','FontSize',10,'Callback',@setNumSim);

% Defaults follow the article: healthy +/-1%, lower 90-95%, higher 105-110% of nominal.
tolPopup.Value       = find(abs(tolValues-0.01)<1e-9,1);
lowerMinPopup.Value  = find(abs(lowerMinValues-0.90)<1e-9,1);
lowerMaxPopup.Value  = find(abs(lowerMaxValues-0.95)<1e-9,1);
higherMinPopup.Value = find(abs(higherMinValues-1.05)<1e-9,1);
higherMaxPopup.Value = find(abs(higherMaxValues-1.10)<1e-9,1);

% Remember the valid selection of every range popup and grey out the items that would make min >= max.
for hp = [lowerMinPopup lowerMaxPopup higherMinPopup higherMaxPopup]
    setappdata(hp,'prevValue',hp.Value);
end
updateRangePopupItems(figMain,'lower');
updateRangePopupItems(figMain,'higher');

%% ================= Parameter Table =================
paramNames = {'Jph (A/cm^2)','Vref (V)','n','Rs','Rsh', ...
    'd_perovskite','d_ETL','d_HTL','mu_n','mu_p'};
nominal0 = nominalByBattery(batteryTypes{1});

paramTableData = cell(10,10);
for i = 1:10
    paramTableData{i,1} = paramNames{i};
    paramTableData{i,2} = nominal0(i);
    paramTableData{i,3} = false;
    paramTableData{i,4} = [];
    paramTableData{i,5} = '';
    paramTableData{i,6} = false;
    paramTableData{i,7} = '';
    paramTableData{i,8} = false;
    paramTableData{i,9} = '';
    paramTableData{i,10} = 500;   % Num Sims
end

% ===== Backup original SDM/DDM parameter table template =====
originalParamNames = paramNames;
originalParamTableTemplate = paramTableData;


paramTable = uitable(figMain,'Data',paramTableData, ...
    'ColumnName',{'Parameter','Nominal','Healthy (x)','tol %','Healthy Range', ...
    'Lower (x)','Lower Range','Higher (x)','Higher Range','Num Sims'}, ...
    'ColumnEditable',[false true true true false true true true true true], ...
    'Units','pixels',...
    'Tag','paramTable');

% ===== Select/Deselect ALL buttons =====

btnAllHealthy = uicontrol(figMain,'Style','pushbutton', ...
    'String','ALL','Units','pixels','Tag','btnAllHealthy','FontSize',9, ...
    'Callback',@toggleHealthyAll);

btnAllLower = uicontrol(figMain,'Style','pushbutton', ...
    'String','ALL','Units','pixels','Tag','btnAllLower','FontSize',9, ...
    'Callback',@toggleLowerAll);

btnAllHigher = uicontrol(figMain,'Style','pushbutton', ...
    'String','ALL','Units','pixels','Tag','btnAllHigher','FontSize',9, ...
    'Callback',@toggleHigherAll);

% ===== Table Display Formatting (Center alignment fix) =====
paramTable.ColumnFormat = {
    'char', ...
    'numeric', ...
    'logical', ...
    'numeric', ...
    'char', ...
    'logical', ...
    'char', ...
    'logical', ...
    'char', ...
    'numeric'};

paramTable.ColumnWidth = {95, 80, 60, 55, 130, 55, 120, 55, 120, 60};
metricNames_SDM = { ...
'Jsc','Voc','Pmax','J_Pmax','V_Pmax',...
'FF','FFmax',...
'int_JdV','int_VdJ',...
'slope_fit','intercept_fit'};
%% ================= Metric Table =================


metricNames_TDM = { ...
'I02/I01','I03/I01','I03/I02','tau_eff','SRH_index', ...
'HI','IAF','CapacitanceFactor','dn3_dV','Tau_stab','LoopArea', ...
'PCE','FF','Voc','Jsc','SShapeIndex', ...
'T80','StabilityScore' };


%% ================= Handles =================

handles.paramTable = paramTable;

handles.metricNames_SDM = metricNames_SDM;
handles.metricNames_TDM = metricNames_TDM;

handles.batteryTypes = batteryTypes;
handles.nominalByBattery = nominalByBattery;
handles.popupBattery = popupBattery;
handles.popupModel = popupModel;
handles.titleText = titleText;
handles.selectedBattery = batteryTypes{1};
handles.selectedModel = 'DDM';
handles.defaultNominal = nominal0;
handles.numSimPopup = numSimPopup;
handles.figVis = [];  
handles.axVis = [];
handles.simPopup = [];    
  
handles.lastSimulation = [];   
handles.simCounter = 0;        
handles.nominalTDM = nominalTDM;
handles.originalParamNames = originalParamNames;
handles.originalParamTableTemplate = originalParamTableTemplate;


guidata(figMain,handles);
autoLayout(figMain);
figMain.SizeChangedFcn = @(src,evt) autoLayout(src);

%% ================= Bottom buttons =================
saveBtn = uicontrol(figMain,'Style','pushbutton', ...
    'String','Save Result', ...
    'Units','pixels', ...
    'Tag','saveBtn',...
    'FontSize',10, 'FontWeight','bold', 'Callback',@saveConfiguration);

simBtn = uicontrol(figMain,'Style','pushbutton', ...
    'String','Run Simulation', ...
    'Units','pixels', ...
    'Tag','simBtn',...
    'FontSize',10, 'FontWeight','bold', 'Callback',@runSimulation);

visBtn = uicontrol(figMain,'Style','pushbutton', ...
    'String','Visualization', ...
    'Units','pixels', ...
    'Tag','visBtn', ...
    'FontSize',10,'FontWeight','bold', ...
    'Enable','off', ...
    'Callback',@openVisualization);

lesBtn = uicontrol(figMain,'Style','pushbutton', ...
    'String','Extract LES29', ...
    'Units','pixels', ...
    'Tag','lesBtn', ...
    'FontSize',10,'FontWeight','bold', ...
    'Enable','off', ...
    'Callback',@extractLES29);

%% ================= Authors and logo (front panel) =================
authorLines = { ...
    'Created as a student project supervised by Damian Grzechca: "Fault Classification in Perovskite Solar Cells Using AI Methods in MATLAB" (Yuquan Feng).', ...
    'Bug fixes: Fatima Ez-Zahiri.', ...
    'Current version: Damian Grzechca.'};
uicontrol(figMain,'Style','text','Tag','authorsText', ...
    'String',authorLines,'HorizontalAlignment','left', ...
    'BackgroundColor','w','ForegroundColor',[0.25 0.25 0.25],'FontSize',8);

% Optional logo: place Logo_80lat.png (or SUT_logo.png / .jpg) in the same folder as this file.
% The image is scaled to fit a fixed box (aspect ratio preserved) in autoLayout.
logoAx = axes(figMain,'Units','pixels','Tag','logoAx','Visible','off','UserData',3);
try
    set(logoAx,'ActivePositionProperty','position');
catch
end
scriptDir = fileparts(mfilename('fullpath'));
logoCandidates = {fullfile(scriptDir,'Logo_80lat.png'), fullfile(scriptDir,'SUT_logo.png'), fullfile(scriptDir,'SUT_logo.jpg')};
for kLogo = 1:numel(logoCandidates)
    if exist(logoCandidates{kLogo},'file')
        try
            [logoImg,logoMap,logoAlpha] = imread(logoCandidates{kLogo});
            if ~isempty(logoMap)
                logoImg = uint8(255*ind2rgb(logoImg,logoMap));
            end
            if isa(logoImg,'uint16'), logoImg = uint8(double(logoImg)/257); end
            if size(logoImg,3) == 1, logoImg = repmat(logoImg,[1 1 3]); end
            logoImg = logoImg(:,:,1:3);
            if ~isempty(logoAlpha)          % transparent background -> white
                aF = double(logoAlpha)/double(intmax(class(logoAlpha)));
                logoImg = uint8(double(logoImg).*aF + 255*(1-aF));
            end
            image(logoAx,logoImg);
            set(logoAx,'Tag','logoAx','Units','pixels');   % image() resets Tag and UserData of the axes
            set(logoAx,'XLim',[0.5 size(logoImg,2)+0.5],'YLim',[0.5 size(logoImg,1)+0.5],'YDir','reverse');
            axis(logoAx,'off');
            try
                logoAx.Toolbar.Visible = 'off';          % hide the zoom/pan icons
                disableDefaultInteractivity(logoAx);
            catch
            end
            logoAx.UserData = size(logoImg,2)/size(logoImg,1);   % width / height
        catch
        end
        break;
    end
end

autoLayout(figMain);   % position the buttons created above


try
    % Start with DDM (model used in the article) and apply the selection so the title shows it.
    popupModel.Value = 2;
    applySelection(applyBtn,[]);

    % Fill tolerance, ranges and number of simulations from the popup defaults.
    setDefaultTol(tolPopup,[]);
    refreshRanges(figMain,'lower');
    refreshRanges(figMain,'higher');
    setNumSim(numSimPopup,[]);
catch ME
    warndlg(['Startup initialisation failed: ' ME.message],'PV J-V Simulator');
end



%% ================= Buttons Callbacks =================
applyBtn.Callback = @applySelection;
paramTable.CellEditCallback = @paramTableEdited;




%% ================= Function Definitions =================

% ================== Apply Selection ==================
function applySelection(~,~)
    fig = gcf;
    h = guidata(fig);

    batt  = h.popupBattery.String{h.popupBattery.Value};
    model = h.popupModel.String{h.popupModel.Value};

   
    if strcmp(model,'TDM')
        warndlg('TDM mode is experimental and was not used in the article. Use SDM or DDM.','TDM');

        TDM_names  = h.nominalTDM.names;
        TDM_values = h.nominalTDM.values;

        nParam = numel(TDM_names);

        newData = cell(nParam, 10);

        for i = 1:nParam
            newData{i,1}  = TDM_names{i};
            newData{i,2}  = TDM_values(i);       % Nominal value
            newData{i,3}  = false;               % tol  (x)
            newData{i,4}  = [];                  % tol %
            newData{i,5}  = '';                  % Healthy
            newData{i,6}  = false;               % Lower  (x)
            newData{i,7}  = '';                  % Lower range
            newData{i,8}  = false;               % Higher  (x)
            newData{i,9}  = '';                  % Higher range
            newData{i,10} = 500;                 % Num Sims
        end

        h.paramTable.Data = newData;
        h.selectedModel  = 'TDM';
        set(h.titleText,'String',['PV: ' batt ' | Model: TDM']);

        h.lastSimulation = [];
        % ===== Update metric table to TDM metrics =====
       
        guidata(fig,h);
        return;
    end

    
   nominal = h.nominalByBattery(batt);

% ===== always restore original SDM/DDM template =====
data = h.originalParamTableTemplate;

for i = 1:10
    data{i,1} = h.originalParamNames{i};   % parameter name
    data{i,2} = nominal(i);
    % nominal value
    if data{i,2} == 0
    switch data{i,1}
        case 'd_perovskite'
            data{i,2} = 5e-7;
        case 'd_ETL'
            data{i,2} = 5e-8;
        case 'd_HTL'
            data{i,2} = 7e-8;
    end
end
    data{i,3} = false;                     % Healthy
    data{i,4} = [];                        % tol
    data{i,5} = '';
    data{i,6} = false;                     % Lower
    data{i,7} = '';
    data{i,8} = false;                     % Higher
    data{i,9} = '';
    data{i,10} = h.paramTable.Data{1,10};  % keep Num Sims
end
    if strcmp(model,'SDM')
        for i = 1:10
            if i <= 4
                data{i,2} = nominal(i);
            else
                data{i,2} = [];
            end
        end
    else  
        for i = 1:10
            data{i,2} = nominal(i);
        end
    end

    h.paramTable.Data   = data;
    h.selectedBattery  = batt;
    h.selectedModel    = model;
    set(h.titleText,'String',['PV: ' batt ' | Model: ' model]);
    
    if strcmp(model,'TDM')
    metricNames = h.metricNames_TDM;
else
    metricNames = h.metricNames_SDM;
end



    h.defaultNominal   = nominal;

guidata(fig,h);

    % Re-apply the tolerance and range popups to the refreshed table.
    setDefaultTol(findobj(fig,'Tag','popTol'),[]);
    refreshRanges(fig,'lower');
    refreshRanges(fig,'higher');
    
end


% ================== Recompute Metrics ==================
function recomputeMetrics(src,event)


   fig = ancestor(src,'figure');
   h = guidata(fig);

   
h.IV_V = {};
h.IV_J = {};
h.metricData = [];

guidata(fig,h);   
   
   data = src.Data;

   popupStr = get(h.numSimPopup,'String');
   popupVal = get(h.numSimPopup,'Value');
   N = str2double(popupStr{popupVal});
     % ===== Detect failures =====
failures = {};

% ===== Healthy =====
failures{end+1} = struct('type','healthy','row',0,'name','Healthy');

% ===== Lower failures =====
for i = 1:size(data,1)
    if isequal(data{i,6},true)

        paramName = data{i,1};  

        failures{end+1} = struct( ...
            'type','lower', ...
            'row',i, ...
            'name',[paramName '  low']);

    end
end

% ===== Higher failures =====
for i = 1:size(data,1)
    if isequal(data{i,8},true)

        paramName = data{i,1};

        failures{end+1} = struct( ...
            'type','higher', ...
            'row',i, ...
            'name',[paramName '  high']);

    end
end

numFailures = length(failures);
totalRuns = N * numFailures;

rng(42, 'twister');





    V = linspace(0,1.3,300)';
    q = 1.602e-19; 
    k = 1.381e-23; 
    T = 298; 
    Vt = k*T/q;

    if strcmp(h.selectedModel,'TDM')
    numMetrics = numel(h.metricNames_TDM);
else
    numMetrics = numel(h.metricNames_SDM);
end

    h.metricData = cell(numFailures,1);
    
h.IV_V = cell(numFailures,1);
h.IV_J = cell(numFailures,1);

for fIdx = 1:numFailures
    h.IV_V{fIdx} = cell(N,1);
    h.IV_J{fIdx} = cell(N,1);
end

for f = 1:numFailures
    h.metricData{f} = cell(numMetrics,1);
end

            
       

for fIdx = 1:numFailures

    failure = failures{fIdx};

    for iSim = 1:N
            
            
            
    if strcmp(h.selectedModel,'TDM')
    p = h.nominalTDM.values;
else
    p = h.defaultNominal;
  

for j = 1:min(size(data,1), length(p))

    nominalVal = p(j);
    if isnumeric(data{j,2}) && isscalar(data{j,2}) && ~isnan(data{j,2})
        nominalVal = data{j,2};      % use the (possibly edited) Nominal column of the table
    end

    isHealthy = data{j,3};
    isLower   = data{j,6};
    isHigher  = data{j,8};

    % ===== Healthy variation =====
    
if data{j,3} && ~isempty(data{j,4})
    tol = data{j,4}/100;
    p(j) = nominalVal * (1 + (2*rand - 1)*tol);
else
    p(j) = nominalVal;
end

    % ===== Apply failure =====
    if failure.row == j
        if strcmp(failure.type,'lower')
            parts = sscanf(data{j,7},'%f ~ %f');
            if numel(parts)~=2
                error('JVSim:range','Lower range of %s is not defined.',data{j,1});
            end
            p(j) = parts(1) + (parts(2)-parts(1))*rand;
            
        elseif strcmp(failure.type,'higher')
            parts = sscanf(data{j,9},'%f ~ %f');
            if numel(parts)~=2
                error('JVSim:range','Higher range of %s is not defined.',data{j,1});
            end
            p(j) = parts(1) + (parts(2)-parts(1))*rand;
            
        end
    end
end  % End of parameter sampling loop (for j)


I = zeros(size(V)); 
model = h.selectedModel;

opts = optimset('Display','off');

for k2 = 1:length(V)

    switch model

        case 'SDM'

    Iph = p(1);
    n   = p(3);

    % ===== mobility =====
    mu_n = p(9);
    mu_p = p(10);

    mobility_factor = (10./mu_n + 10./mu_p)/2;

    Rs  = p(4) * mobility_factor;   
    Rsh = max(p(5),50);

    % ===== thickness =====
    d_pero = p(6);
    d_etl  = p(7);
    d_htl  = p(8);

    thickness_factor = (d_pero/500e-9)^0.3 ...
                     * (d_etl/50e-9)^(-0.2) ...
                     * (d_htl/70e-9)^(-0.2);

    Iph = Iph * thickness_factor;
    % ============================

    Voc_param = p(2);   

I0 = Iph / (exp(Voc_param/(n*Vt)) - 1);

            func = @(I) I - Iph ...
                + I0*(exp((V(k2)+I*Rs)/(n*Vt))-1) ...
                + (V(k2)+I*Rs)/Rsh;


        case 'DDM'

    Iph = p(1);
    n   = p(3);

    mu_n = p(9);
    mu_p = p(10);

    mobility_factor = (10./mu_n + 10./mu_p)/2;

    Rs  = p(4) * mobility_factor;
    Rsh = max(p(5),50);

    
    d_pero = p(6);
    d_etl  = p(7);
    d_htl  = p(8);

    thickness_factor = (d_pero/500e-9)^0.3 ...
                     * (d_etl/50e-9)^(-0.2) ...
                     * (d_htl/70e-9)^(-0.2);

    Iph = Iph * thickness_factor;
    % ==================

    Voc_param = p(2);

I01 = Iph / (exp(Voc_param/(n*Vt)) - 1);
I02 = I01 * 0.1;

            func = @(I) I - Iph ...
                + I01*(exp((V(k2)+I*Rs)/(n*Vt))-1) ...
                + I02*(exp((V(k2)+I*Rs)/(2*n*Vt))-1) ...
                + (V(k2)+I*Rs)/Rsh;


        case 'TDM'

            Jph = p(1);
            J01 = p(2);
            J02 = p(3);
            J03 = p(4);
            n1  = p(5);
            n2  = p(6);
            n3  = p(7);
            Rs  = p(8);
            Rsh = max(p(9),50);

            Iph = Jph;

            func = @(I) I - Jph ...
                + J01*(exp((V(k2)+I*Rs)/(n1*Vt))-1) ...
                + J02*(exp((V(k2)+I*Rs)/(n2*Vt))-1) ...
                + J03*(exp((V(k2)+I*Rs)/(n3*Vt))-1) ...
                + (V(k2)+I*Rs)/Rsh;

    end


    if k2 == 1
        Iinit = Iph;
    else
        Iinit = I(k2-1);
    end

    try
        I(k2) = fzero(func,Iinit,opts);
    catch
        I(k2) = Iinit;
    end

end
                                    
          J = I;


idxVoc = find(J <= 0, 1);

if ~isempty(idxVoc)
    J(idxVoc:end) = 0;
end

J (J < 0) = 0;
          h.IV_V{fIdx}{iSim} = V;
          h.IV_J{fIdx}{iSim} = J;
P = V.*J;

if strcmp(h.selectedModel,'TDM')


    Jph = p(1); 
    J01 = p(2); 
    J02 = p(3); 
    J03 = p(4);
    n2  = p(6);

    metrics = zeros(1,18);

    metrics(1) = J02/J01;
    metrics(2) = J03/J01;
    metrics(3) = J03/J02;
    metrics(4) = 1/(J01+J02+J03);     
    metrics(5) = J02*n2;               

    metrics(6:11) = NaN;

    [pm,idx] = max(P);
    Voc = V(find(J<=0,1,'first'));
    if isempty(Voc), Voc = V(end); end

    FF = pm/(J(1)*Voc+eps);

    metrics(12) = pm;        
    metrics(13) = FF;
    metrics(14) = Voc;
    metrics(15) = J(1);
    metrics(16) = abs(min(diff(J)./diff(V)));

    metrics(17:18) = NaN;

    for m = 1:18
        h.metricData{fIdx}{m}(iSim) = metrics(m);
end

else

   % ===== SDM / DDM =====

h.metricData{fIdx}{1}(iSim) = J(1);

idxJ0 = find(J <= 0, 1, 'first');
if isempty(idxJ0), idxJ0 = length(V); end
Voc_val = V(idxJ0);

h.metricData{fIdx}{2}(iSim) = Voc_val;

[pm,idx] = max(P);
h.metricData{fIdx}{3}(iSim) = pm;
h.metricData{fIdx}{4}(iSim) = J(idx);
h.metricData{fIdx}{5}(iSim) = V(idx);

FF = pm/(J(1)*Voc_val+eps);

% ===== FFmax =====
n = p(3);
Voc_norm = Voc_val/(n*Vt);
FFmax = (Voc_norm - log(Voc_norm + 0.72)) / (Voc_norm + 1);

h.metricData{fIdx}{6}(iSim) = FF;
h.metricData{fIdx}{7}(iSim) = FFmax;

h.metricData{fIdx}{8}(iSim) = trapz(V,J);
h.metricData{fIdx}{9}(iSim) = trapz(J,V);

pf = polyfit(V(1:idx),J(1:idx),1);
h.metricData{fIdx}{10}(iSim) = pf(1);
h.metricData{fIdx}{11}(iSim) = pf(2);



       end
       
    end
end

h.lastSimulation.MetricResults = h.metricData;
h.lastSimulation.NumFailures = numFailures;
h.lastSimulation.NumPerFailure = N;

h.lastSimulation.IV_V = h.IV_V;
h.lastSimulation.IV_J = h.IV_J;

h.failureNames = cellfun(@(x) x.name, failures, 'UniformOutput', false);
guidata(fig, h);
end
end

% ================== Update Metric Plot ==================
function updateMetricPlot(metricTableHandle, ax, runIndex)
% One sub-plot per ticked metric (maximum 4, 2 x 2 layout). Every sub-plot shows one box per
% fault class; the metric name is above the plot and the class descriptions are on the X axis.

    fig1 = findobj('Type','figure','Name','PV J-V Simulator v3.0');
    if isempty(fig1)
        return;
    end
    h1 = guidata(fig1);

    if nargin < 2 || isempty(ax) || ~ishandle(ax) || ~strcmp(get(ax,'Type'),'axes')
        return;
    end
    figVis = ancestor(ax,'figure');
    maxPlots = 4;

    delete(findobj(figVis,'Tag','visMetricAx'));       % remove the sub-plots of the previous call

    metricData = metricTableHandle.Data;
    metricIdxs = find(cell2mat(metricData(:,2)));
    cla(ax);
    if isempty(metricIdxs)
        set(ax,'Visible','on');
        xlabel(ax,''); ylabel(ax,'');
        title(ax,'Please select at least one metric (maximum 4)');
        return;
    end
    metricIdxs = metricIdxs(1:min(maxPlots,numel(metricIdxs)));

    % the large axes is used by the IV-curve mode only
    title(ax,''); xlabel(ax,''); ylabel(ax,'');
    set(ax,'Visible','off');

    if strcmp(h1.selectedModel,'TDM')
        currentMetricNames = h1.metricNames_TDM;
        currentUnits = repmat({''},1,numel(currentMetricNames));
    else
        currentMetricNames = h1.metricNames_SDM;
        % Jsc, Voc, Pmax, J_Pmax, V_Pmax, FF, FFmax, int_JdV, int_VdJ, slope_fit, intercept_fit
        currentUnits = {'A/cm^2','V','W/cm^2','A/cm^2','V','-','-', ...
                        'W/cm^2','W/cm^2','A/(cm^2 V)','A/cm^2'};
    end

    nF = length(h1.metricData);
    if runIndex == 0
        fRange = 1:nF;
    else
        fRange = runIndex;
    end

    % Fault-class labels: parameter and direction, without the unit in brackets
    classLabels = h1.failureNames;
    classLabels = regexprep(classLabels,'\s*\([^)]*\)','');
    classLabels = regexprep(classLabels,'\s+',' ');

    n = numel(metricIdxs);
    for m = 1:n
        mi = metricIdxs(m);
        axm = axes(figVis,'Units','pixels','Tag','visMetricAx','UserData',m);
        hold(axm,'on');
        axm.TickLabelInterpreter = 'none';
        if n >= 3
            axm.FontSize = 8;
        end

        for fIdx = fRange
            if mi <= length(h1.metricData{fIdx})
                vec = h1.metricData{fIdx}{mi};
                if ~isempty(vec)
                    boxchart(axm, ones(numel(vec),1)*fIdx, vec(:), 'BoxWidth',0.6);
                end
            end
        end
        xticks(axm, fRange);
        xticklabels(axm, classLabels(fRange));
        xtickangle(axm,60);
        xlim(axm,[min(fRange)-0.8, max(fRange)+0.8]);

        if isempty(currentUnits{mi}) || strcmp(currentUnits{mi},'-')
            yl = currentMetricNames{mi};
        else
            yl = sprintf('%s (%s)', currentMetricNames{mi}, currentUnits{mi});
        end
        title(axm, currentMetricNames{mi}, 'Interpreter','none');
        ylabel(axm, yl, 'Interpreter','none');
        if n <= 2
            xlabel(axm,'Fault class (parameter, direction)','Interpreter','none');
        end
        grid(axm,'on');
        ylim(axm,'auto');
        hold(axm,'off');
    end

    visLayout(figVis,[]);
end

% ================== Save Configuration ==================
function saveConfiguration(~,~)

    fig = gcf; 
    h = guidata(fig);

    if ~isfield(h,'lastSimulation') || isempty(h.lastSimulation)
        msgbox('Please run simulation before saving','Error','error');
        return;
    end

    sim = h.lastSimulation;

    
    data = struct();

    % ===== input =====
    data.input.PV_type = h.selectedBattery;
    data.input.model   = h.selectedModel;

    data.input.simulatorVersion = 'v3.0';
    data.input.randomSeed       = 42;                 % rng(42,'twister') in recomputeMetrics
    data.input.timestamp        = sim.timestamp;
    data.input.numPerClass      = sim.NumPerFailure;
    data.input.parameterTable   = h.paramTable.Data;  % nominal, healthy tolerance, lower/higher ranges, Num Sims
    data.input.parameterTableColumns = h.paramTable.ColumnName;

    % ===== nominal  =====
    paramTable = h.paramTable.Data;
    for i = 1:size(paramTable,1)
        name = matlab.lang.makeValidName(paramTable{i,1});
        data.input.nominal.(name) = paramTable{i,2};
    end

    % ===== output =====
    data.output.failure = struct();
    if isfield(h,'failureNames')
        data.output.failureNames = h.failureNames;   % class order of data.output.failure
    end

    IV_V = sim.IV_V;
    IV_J = sim.IV_J;

    for f = 1:length(IV_V)

        for iSim = 1:length(IV_V{f})

            data.output.failure(f).IV{iSim} = ...
                [IV_V{f}{iSim}, IV_J{f}{iSim}];

        end

    end

    
    filename = 'PV_Simulator_Data.mat';

    if exist(filename,'file')
        S = load(filename);
        if isfield(S,'data_all')
            data_all = S.data_all;
        else
            data_all = {};
        end
    else
        data_all = {};
    end

    data_all{end+1} = data;

    save(filename,'data_all','-v7.3');

    
    msgbox('Saved to MATLAB file successfully!');

end


% ================== Default Tolerance ==================
function setDefaultTol(src,~)
    fig = gcf; 
    h = guidata(fig);
    tol = str2double(src.String{src.Value});
    data = h.paramTable.Data;
    for i=1:size(data,1)
        nominal = data{i,2};
        if ~isempty(nominal)
            data{i,4} = tol*100;
            
        end
    end
    h.paramTable.Data = data;
    updateHealthyRange(h);
    h.lastSimulation = [];   

    guidata(fig,h);
    
end

% ================== Parameter Table Edit ==================
function paramTableEdited(src,event)
    fig = ancestor(src,'figure'); 
    h = guidata(fig);
    row = event.Indices(1); 
    col = event.Indices(2);

    if col == 4
        % Per-parameter healthy tolerance in % (any value set by the default tolerance can be overwritten here).
        newVal = event.NewData;
        if ischar(newVal) || isstring(newVal), newVal = str2double(newVal); end
        if isempty(newVal) || ~isnumeric(newVal) || ~isscalar(newVal) || isnan(newVal) || newVal < 0 || newVal > 50
            h.paramTable.Data{row,4} = event.PreviousData;
            warndlg('Tolerance must be a number between 0 and 50 (percent). The previous value was restored.','Tolerance');
        else
            h.paramTable.Data{row,4} = newVal;
        end
        updateHealthyRange(h);
    end
    h.lastSimulation = [];   

    guidata(fig,h);
end


% ================== Lower/Upper Range Functions ==================
function setLowerMin(src,~)
    rangePopupChanged(src);
end

function setLowerMax(src,~)
    rangePopupChanged(src);
end

function setHigherMin(src,~)
    rangePopupChanged(src);
end

function setHigherMax(src,~)
    rangePopupChanged(src);
end

function rangePopupChanged(src)
    % A min item that is not below the current max (or a max item that is not above the
    % current min) is shown in grey and cannot be kept: the previous selection is restored.
    fig = ancestor(src,'figure');
    if any(strcmp(src.Tag,{'popLowerMin','popLowerMax'}))
        which = 'lower';
        pMin = findobj(fig,'Tag','popLowerMin');
        pMax = findobj(fig,'Tag','popLowerMax');
    else
        which = 'higher';
        pMin = findobj(fig,'Tag','popHigherMin');
        pMax = findobj(fig,'Tag','popHigherMax');
    end
    if pMin.UserData(pMin.Value) >= pMax.UserData(pMax.Value)
        src.Value = getappdata(src,'prevValue');
        beep;
    end
    setappdata(src,'prevValue',src.Value);
    updateRangePopupItems(fig,which);
    refreshRanges(fig,which);
end

function updateRangePopupItems(fig,which)
    % Greys out invalid items: max items <= selected min, min items >= selected max.
    if strcmp(which,'lower')
        pMin = findobj(fig,'Tag','popLowerMin');
        pMax = findobj(fig,'Tag','popLowerMax');
    else
        pMin = findobj(fig,'Tag','popHigherMin');
        pMax = findobj(fig,'Tag','popHigherMax');
    end
    vMin = pMin.UserData(pMin.Value);
    vMax = pMax.UserData(pMax.Value);
    set(pMin,'String',rangeItemStrings(pMin.UserData, pMin.UserData >= vMax));
    set(pMax,'String',rangeItemStrings(pMax.UserData, pMax.UserData <= vMin));
end

function str = rangeItemStrings(vals,disabled)
    useHtml = true;     % set to false if your MATLAB release does not render HTML in pop-up menus
    str = cell(numel(vals),1);
    for k = 1:numel(vals)
        t = sprintf('%.2f',vals(k));
        if disabled(k) && useHtml
            str{k} = ['<html><font color="#B0B0B0">' t '</font></html>'];
        else
            str{k} = t;
        end
    end
end

function refreshRanges(fig,which)
    % Rebuilds the Lower / Higher range column from BOTH popups (min and max),
    % so the order in which they are changed does not matter.
    h = guidata(fig);
    if strcmp(which,'lower')
        pMin = findobj(fig,'Tag','popLowerMin');
        pMax = findobj(fig,'Tag','popLowerMax');
        col = 7;  label = 'Lower';
    else
        pMin = findobj(fig,'Tag','popHigherMin');
        pMax = findobj(fig,'Tag','popHigherMax');
        col = 9;  label = 'Higher';
    end
    rmin = pMin.UserData(pMin.Value);
    rmax = pMax.UserData(pMax.Value);
    if rmin > rmax
        warndlg(sprintf('%s min (%.2f) must not exceed %s max (%.2f). Range not updated.', ...
            label, rmin, label, rmax),'Range');
        return;
    end
    data = h.paramTable.Data;
    for i = 1:size(data,1)
        Xn = data{i,2};
        if ~isempty(Xn)
            data{i,col} = sprintf('%.4g ~ %.4g', rmin*Xn, rmax*Xn);
        end
    end
    h.paramTable.Data = data;
    h.lastSimulation = [];
    guidata(fig,h);
end

function updateHealthyRange(h)
    data = h.paramTable.Data;
    for i = 1:size(data,1)
        nominal = data{i,2};
        tol = data{i,4}/100;   
        if ~isempty(nominal) && ~isempty(tol)
            lower = nominal*(1-tol);
            upper = nominal*(1+tol);
            data{i,5} = sprintf('    %.4g ~ %.4g', lower, upper);   % leading spaces separate it from the tol % column
        else
            data{i,5} = '';
        end
    end
    h.paramTable.Data = data;
    guidata(gcf,h);
end



% ================== Run Simulation ==================
function runSimulation(~,~)

    fig = gcf;
    h = guidata(fig);

    wb = waitbar(0,'Simulating... please wait');

        
    h.metricData = {};
    h.IV_V = {};
    h.IV_J = {};
    h.lastSimulation = [];

    guidata(fig,h);   



    guidata(fig,h);


    
    h.metricData = [];
    h.IV_V = {};
    h.IV_J = {};
    

   recomputeMetrics(h.paramTable, []);

h = guidata(fig);

sim = struct();   

sim.PV_Type = h.selectedBattery;
sim.Model = h.selectedModel;
sim.ParameterTable = h.paramTable.Data;

sim.MetricResults = h.metricData;
sim.NumFailures = length(h.IV_V);
sim.NumPerFailure = length(h.IV_V{1});
sim.IV_V = h.IV_V;
sim.IV_J = h.IV_J;
sim.timestamp = datestr(now,'yyyy-mm-dd HH:MM:SS');

h.lastSimulation = sim;

guidata(fig,h);

% ===== enable visualization button after run =====
visBtn = findobj(fig,'Tag','visBtn');
if ~isempty(visBtn)
    set(visBtn,'Enable','on');
end
lesBtn = findobj(fig,'Tag','lesBtn');
if ~isempty(lesBtn)
    set(lesBtn,'Enable','on');
end

% =====  Visualization run list =====
if ~isempty(h.figVis) && isvalid(h.figVis)

    popupStrings = ['All Runs', h.failureNames];

    set(h.simPopup,'String',popupStrings,'Value',1);

end
guidata(fig,h);
    close(wb);
end



% ================== Set Number of Simulations ==================
function setNumSim(src,~)
    fig = gcf; h = guidata(fig);
    numSims = str2double(src.String{src.Value});
    data = h.paramTable.Data;
    for i = 1:size(data,1), data{i,10} = numSims; 
    end
    h.paramTable.Data = data;
    h.lastSimulation = [];   

    guidata(fig,h);
    
end


function selectSimulation(src,~)

    fig1 = findobj('Type','figure','Name','PV J-V Simulator v3.0');
    if isempty(fig1), return; end
    h = guidata(fig1);

    runIndex = src.Value - 1;   % 0 = all runs

    cla(h.axVis);
    if h.modePopup.Value == 1
        plotIVCurves(h, h.axVis, runIndex);          % IV mode
    else
        updateMetricPlot(h.metricTableVis, h.axVis, runIndex);   % metric mode
    end
end



function metricSelectionChanged(src,evt)

fig1 = findobj('Type','figure','Name','PV J-V Simulator v3.0');

if isempty(fig1)
    return;
end

h = guidata(fig1);

if isempty(h.figVis) || ~isvalid(h.figVis)
    return;
end

if isempty(h.axVis) || ~isvalid(h.axVis)
    return;
end

% at most 4 metrics (2 x 2 sub-plots): undo the tick that exceeds the limit
data = src.Data;
if sum(cell2mat(data(:,2))) > 4 && ~isempty(evt) && isprop(evt,'Indices') && evt.Indices(2) == 2
    data{evt.Indices(1),2} = false;
    src.Data = data;
    warndlg('At most 4 metrics can be shown at the same time (2 x 2 sub-plots). Clear a metric first.','Metrics');
end

if h.modePopup.Value == 2
    runIndex = h.simPopup.Value - 1;
    updateMetricPlot(h.metricTableVis, h.axVis, runIndex);
end

end


function autoLayout(fig)

    pos = fig.Position;
    W = pos(3);
    H = pos(4);

    margin = 15;
    buttonHeight = 28;
    rowH = 24;
    x0 = margin;

    % ---- row 1: selection text on the left, PV type / model / apply on its right ----
    y = H - 42;
    placeCtl(fig,'titleText', x0,  y+1, 250, 22);
    placeCtl(fig,'lblPV',     268, y-3, 72, 20);
    placeCtl(fig,'popPV',     345, y, 130, rowH);
    placeCtl(fig,'lblModel',  485, y-3, 50, 20);
    placeCtl(fig,'popModel',  540, y, 75, rowH);
    placeCtl(fig,'applyBtn',  625, y, 115, rowH);

    % ---- row 2: default tolerance (Healthy ALL next to it) and number of simulations ----
    y = H - 78;
    placeCtl(fig,'lblTol',        x0,       y-3, 95, 20);
    placeCtl(fig,'popTol',        x0+100,   y, 60, rowH);
    placeCtl(fig,'btnAllHealthy', x0+165,   y, 40, rowH);
    placeCtl(fig,'lblNumSim',     x0+240,   y-3, 75, 20);
    placeCtl(fig,'popNumSim',     x0+320,   y, 65, rowH);

    % ---- row 3: Lower range, ALL next to it ----
    y = H - 108;
    placeCtl(fig,'lblLowerMin',   x0,       y-3, 95, 20);
    placeCtl(fig,'popLowerMin',   x0+100,   y, 60, rowH);
    placeCtl(fig,'lblLowerMax',   x0+165,   y-3, 75, 20);
    placeCtl(fig,'popLowerMax',   x0+245,   y, 60, rowH);
    placeCtl(fig,'btnAllLower',   x0+310,   y, 40, rowH);

    % ---- row 4: Higher range, ALL next to it ----
    y = H - 138;
    placeCtl(fig,'lblHigherMin',  x0,       y-3, 95, 20);
    placeCtl(fig,'popHigherMin',  x0+100,   y, 60, rowH);
    placeCtl(fig,'lblHigherMax',  x0+165,   y-3, 75, 20);
    placeCtl(fig,'popHigherMax',  x0+245,   y, 60, rowH);
    placeCtl(fig,'btnAllHigher',  x0+310,   y, 40, rowH);

    % ---- parameter table (room for 13 rows) and bottom buttons ----
    topHeight = 150;
    paramHeight = 255;
    tableY = H - topHeight - paramHeight;

    paramTable = findobj(fig,'Tag','paramTable');
    if ~isempty(paramTable)
        paramTable.Position = [margin, tableY, min(W-2*margin, 880), paramHeight];
    end

    btnY = max(10, tableY - buttonHeight - 10);
    placeCtl(fig,'saveBtn', margin,       btnY, 110, buttonHeight);
    placeCtl(fig,'simBtn',  margin + 120, btnY, 130, buttonHeight);
    placeCtl(fig,'visBtn',  margin + 260, btnY, 110, buttonHeight);
    placeCtl(fig,'lesBtn',  margin + 380, btnY, 130, buttonHeight);

    % ---- authors: bottom row, to the right of the buttons ----
    authX = margin + 520;
    placeCtl(fig,'authorsText', authX, max(2,btnY-26), max(150, W-authX-margin), 62);

    % ---- logo: scaled into a 260 x 90 px box at the top right, aspect ratio preserved ----
    logo = findobj(fig,'Tag','logoAx');
    if ~isempty(logo)
        asp = logo(1).UserData;
        if ~isscalar(asp) || ~isnumeric(asp) || asp <= 0, asp = 3; end
        bw = 260;  bh = 90;
        if bw/bh > asp
            ph = bh;  pw = bh*asp;
        else
            pw = bw;  ph = bw/asp;
        end
        logo(1).Position = [W-margin-pw, H-52-ph, pw, ph];
    end
end

function placeCtl(fig,tag,x,y,w,h)
    obj = findobj(fig,'Tag',tag);
    if ~isempty(obj)
        obj(1).Position = [x y w h];
    end
end

function visLayout(fig,~)
    p = fig.Position;
    W = p(3);
    H = p(4);
    margin = 12;
    tblW = 230;      % width of the left column (mode selector, metric panel and run list)
    ctlH = 24;
    gap = 8;

    tbl = findobj(fig,'Tag','visTable');
    ax  = findobj(fig,'Tag','visAxes');
    sp  = findobj(fig,'Tag','visSim');
    md  = findobj(fig,'Tag','visMode');

    % ---- left column, top to bottom: mode selector, metric table, run list ----
    if ~isempty(md)
        md.Position = [margin, H - margin - ctlH, tblW, ctlH];
    end

    nRows = 11;
    if ~isempty(tbl) && ~isempty(tbl.Data)
        nRows = size(tbl.Data,1);
    end
    tblH = min(26 + 20*nRows, H - 2*margin - 2*ctlH - 2*gap);
    tblY = H - margin - ctlH - gap - tblH;
    if ~isempty(tbl)
        tbl.Position = [margin, tblY, tblW, tblH];
    end
    if ~isempty(sp)
        sp.Position = [margin, tblY - gap - ctlH, tblW, ctlH];
    end

    % ---- right column: the plot uses the full height ----
    xR = tblW + 2*margin;
    wR = max(100, W - xR - margin);
    areaH = max(100, H - 2*margin);
    if ~isempty(ax)
        ax.OuterPosition = [xR, margin, wR, areaH];
    end

    % ---- metric sub-plots: 1 -> 1 x 1, 2 -> 2 rows x 1 column, 3-4 -> 2 x 2 ----
    mAx = findobj(fig,'Tag','visMetricAx');
    if ~isempty(mAx)
        [~,ord] = sort(arrayfun(@(a) a.UserData, mAx));
        mAx = mAx(ord);
        n = numel(mAx);
        if n == 1
            nr = 1;  nc = 1;
        elseif n == 2
            nr = 2;  nc = 1;
        else
            nr = 2;  nc = 2;
        end
        cw = wR/nc;
        ch = areaH/nr;
        for k = 1:n
            r = ceil(k/nc);
            c = mod(k-1,nc) + 1;
            mAx(k).OuterPosition = [xR + (c-1)*cw, margin + (nr-r)*ch, cw, ch];
        end
    end
end

function plotIVCurves(h, ax, runIndex)

    delete(findobj(ancestor(ax,'figure'),'Tag','visMetricAx'));   % leave the metric sub-plots
    set(ax,'Visible','on');
    cla(ax);        
    hold(ax,'on');
    set(ax,'XTickMode','auto','XTickLabelMode','auto','XLimMode','auto');   % reset ticks left by the metric plot
    xtickangle(ax,0);

    IV_V = h.lastSimulation.IV_V;
    IV_J = h.lastSimulation.IV_J;

    if isempty(IV_V)
        title(ax,'No IV data');
        return;
    end

    % ===== All Runs =====
    if runIndex == 0

        for f = 1:length(IV_V)

            for i = 1:length(IV_V{f})

                plot(ax, IV_V{f}{i}, IV_J{f}{i});

            end

        end

        title(ax,'All IV Curves');

    % =====  Failure =====
    else

        failureIdx = runIndex;

        if failureIdx <= length(IV_V)

            
            if isempty(IV_V{failureIdx})
                title(ax,'No data for this failure');
                return;
            end

            for iSim = 1:length(IV_V{failureIdx})

                plot(ax, IV_V{failureIdx}{iSim}, IV_J{failureIdx}{iSim});

            end

            
            if isfield(h,'failureNames')
                title(ax, h.failureNames{failureIdx});
            else
                title(ax, sprintf('Failure %d', failureIdx));
            end

        end

    end

    xlabel(ax,'Voltage (V)');
    ylabel(ax,'Current density (A/cm^2)');
    grid(ax,'on');

    hold(ax,'off');  
end





function changeVisualizationMode(src,~)

    fig1 = findobj('Type','figure','Name','PV J-V Simulator v3.0');
    if isempty(fig1), return; end
    h = guidata(fig1);

    modeValue = src.Value;

    cla(h.axVis);

    if modeValue == 1
       
        plotIVCurves(h, h.axVis, 0);

    else
        
        updateMetricPlot(h.metricTableVis, h.axVis, 0);

    end

end



function toggleHealthyAll(~,~)

    fig = gcf;
    h = guidata(fig);
    data = h.paramTable.Data;

    current = cell2mat(data(:,3));
    newState = ~all(current);

    for i = 1:size(data,1)
        data{i,3} = newState;
    end

    h.paramTable.Data = data;
    h.lastSimulation = [];   % the selection changed: old results are no longer valid
    guidata(fig,h);

end


function toggleLowerAll(~,~)

    fig = gcf;
    h = guidata(fig);
    data = h.paramTable.Data;

    current = cell2mat(data(:,6));
    newState = ~all(current);

    for i = 1:size(data,1)
        data{i,6} = newState;
    end

    h.paramTable.Data = data;
    h.lastSimulation = [];   % the selection changed: old results are no longer valid
    guidata(fig,h);

end




function toggleHigherAll(~,~)

    fig = gcf;
    h = guidata(fig);
    data = h.paramTable.Data;

    current = cell2mat(data(:,8));
    newState = ~all(current);

    for i = 1:size(data,1)
        data{i,8} = newState;
    end

    h.paramTable.Data = data;
    h.lastSimulation = [];   % the selection changed: old results are no longer valid
    guidata(fig,h);

end



function openVisualization(~,~)

fig = findobj('Type','figure','Name','PV J-V Simulator v3.0');
if isempty(fig)
    return;
end

h = guidata(fig);

if isempty(h.lastSimulation)
    msgbox('Please run simulation first');
    return;
end

% ===== place the visualization window on the same monitor as the main window =====
mp   = fig.Position;
mons = get(0,'MonitorPositions');
cx = mp(1) + mp(3)/2;
cy = mp(2) + mp(4)/2;
mon = mons(1,:);
for kMon = 1:size(mons,1)
    if cx >= mons(kMon,1) && cx < mons(kMon,1)+mons(kMon,3) && ...
       cy >= mons(kMon,2) && cy < mons(kMon,2)+mons(kMon,4)
        mon = mons(kMon,:);
        break;
    end
end
visW = min(900, round(0.9*mon(3)));
visH = min(520, round(0.8*mon(4)));
visX = mon(1) + round((mon(3)-visW)/2);
visY = mon(2) + max(30, min(round((mon(4)-visH)/2), mon(4)-visH-90));

% ===== create visualization window if not exist =====
if isempty(h.figVis) || ~isvalid(h.figVis)

    h.figVis = figure('Name','Visualization card', ...
        'Position',[visX visY visW visH], ...
        'Color','w', ...
        'SizeChangedFcn',@visLayout);

    h.axVis = axes(h.figVis,'Units','pixels','Tag','visAxes');

    h.metricTableVis = uitable(h.figVis,...
        'Units','pixels',...
        'Tag','visTable',...
        'ColumnName',{'Metric','Show'},...
        'ColumnWidth',{130, 50},...
        'ColumnEditable',[false true],...
        'CellEditCallback',@metricSelectionChanged);

    grid(h.axVis,'on');

    h.simPopup = uicontrol(h.figVis,'Style','popupmenu', ...
        'Units','pixels', ...
        'Tag','visSim', ...
        'FontSize',10, ...
        'Callback',@selectSimulation);

    h.modePopup = uicontrol(h.figVis,'Style','popupmenu', ...
        'Units','pixels', ...
        'Tag','visMode', ...
        'String',{'IV Curves','Metric Distribution'}, ...
        'FontSize',10, ...
        'Callback',@changeVisualizationMode);

    visLayout(h.figVis,[]);
else
    set(h.figVis,'Position',[visX visY visW visH]);   % move it next to the main window
end
% ===== populate run list =====
popupStrings = ['All Runs', h.failureNames];

set(h.simPopup,'String',popupStrings,'Value',1);

% ===== show IV curves =====
figure(h.figVis);
if strcmp(h.selectedModel,'TDM')
    metricNames = h.metricNames_TDM;
else
    metricNames = h.metricNames_SDM;
end

set(h.metricTableVis,'Data',...
    [metricNames' num2cell(false(numel(metricNames),1))]);
visLayout(h.figVis,[]);   % re-fit the metric panel to its number of rows
set(h.modePopup,'Value',1);
plotIVCurves(h, h.axVis, 0);

guidata(fig,h);

end


% ================== LES29 (region-aware local electrical signatures) ==================
% Implements Section 2.3 of the article: voltage normalization u = V/Voc, four electrical
% regions (short-circuit vicinity, pre-knee, knee, high voltage), M = 10 segments distributed
% 1/4/3/2 over the regions, local linear fits J = a*V + b, and deviations from the mean of
% healthy reference curves. Output: 10 centre-current + 10 slope + 9 adjacent-slope deviations.
% The classifier of the article is NOT part of this file.
function extractLES29(~,~)

    fig = findobj('Type','figure','Name','PV J-V Simulator v3.0');
    if isempty(fig), return; end
    fig = fig(1);
    h = guidata(fig);

    if ~isfield(h,'lastSimulation') || isempty(h.lastSimulation)
        msgbox('Please run the simulation first','LES29','warn');
        return;
    end

    sim = h.lastSimulation;
    if numel(sim.IV_V{1}) < 5
        msgbox('Use at least 5 simulations per class to extract LES29.','LES29','warn');
        return;
    end

    choice = questdlg(['Region boundaries: derived from the healthy reference curves ' ...
        '(method of the article), or the fixed values reported in the article ' ...
        '[0.12 0.9133 0.9667 1.0]?'], 'LES29 region boundaries', ...
        'Healthy-derived','Article values','Cancel','Healthy-derived');
    if isempty(choice) || strcmp(choice,'Cancel'), return; end
    if strcmp(choice,'Article values')
        boundaryMode = 'paper';
    else
        boundaryMode = 'healthy';
    end

    wb = waitbar(0,'Extracting LES29 features...');
    cleanupWb = onCleanup(@() close(wb));
    try
        LES = computeLES29(sim.IV_V, sim.IV_J, h.failureNames, boundaryMode, 0.6, wb);
    catch err
        msgbox(err.message,'LES29 error','error');
        return;
    end

    h.lastLES = LES;
    guidata(fig,h);

    [file,folder] = uiputfile({'*.mat','MATLAB file (*.mat)'; '*.csv','CSV file (*.csv)'}, ...
        'Save LES29 features','LES29_features.mat');
    if ~isequal(file,0)
        fullName = fullfile(folder,file);
        [~,~,ext] = fileparts(fullName);
        if strcmpi(ext,'.csv')
            T = array2table(LES.X,'VariableNames',LES.featureNames);
            T.Class = LES.classNames(LES.y);
            T.IsReference = LES.isReference;
            writetable(T,fullName);
        else
            save(fullName,'LES','-v7');
        end
    end

    plotLES29Segmentation(LES);
end

function LES = computeLES29(IV_V, IV_J, classNames, boundaryMode, refFraction, wb)
% IV_V, IV_J : cell{class}{curve}; class 1 must be the healthy class.

    nCls  = numel(IV_V);
    N0    = numel(IV_V{1});
    nRef  = max(2, round(refFraction*N0));       % first 60 % of healthy curves = reference
    nSegPerRegion = [1 4 3 2];                    % LES29: S1 | S2-S5 | S6-S8 | S9-S10
    uGrid = (0:299)'/300;                         % grid used for the healthy boundary estimate
    uSeg  = linspace(0,1,300)';                   % normalized grid used for the local fits

    % ----- region boundaries -----
    if strcmp(boundaryMode,'paper')
        uReg = [0.12 0.9133 0.9667 1.0];
    else
        Jn = zeros(300,nRef);
        for i = 1:nRef
            V = IV_V{1}{i};  J = IV_J{1}{i};
            Voc = vocOf(V,J);
            if isnan(Voc), error('LES29:voc','Healthy curve %d has no valid open-circuit voltage.',i); end
            Jn(:,i) = interp1(V,J,uGrid*Voc,'linear','extrap');
        end
        m  = movmean(mean(Jn,2),9);                % nine-point moving average
        g  = abs(gradient(m,uGrid));
        gm = max(g);
        i1 = find(uGrid >= 0.30 & g >= 0.15*gm, 1, 'first');    % knee onset
        if isempty(i1)
            error('LES29:knee','The knee region could not be detected from the healthy curves.');
        end
        i2 = find((1:300)' > i1 & g >= 0.65*gm, 1, 'first');    % knee end
        if isempty(i2)
            error('LES29:knee','The knee region could not be detected from the healthy curves.');
        end
        uReg = [0.12 uGrid(i1) uGrid(i2) 1.0];
    end

    % ----- segment edges (equally spaced inside each region) -----
    regEdges = [0 uReg];
    edges = [];
    for r = 1:4
        e = linspace(regEdges(r),regEdges(r+1),nSegPerRegion(r)+1);
        edges = [edges, e(1:end-1)]; %#ok<AGROW>
    end
    edges = [edges, 1];
    M = numel(edges) - 1;                          % 10 segments

    % ----- raw descriptors for every curve: [centre current (M), slope (M), slope difference (M-1)] -----
    nPer = cellfun(@numel,IV_V);
    nTot = sum(nPer);
    raw  = nan(nTot, 3*M-1);
    y    = zeros(nTot,1);
    sampleIdx = zeros(nTot,1);
    row = 0;
    for f = 1:nCls
        for i = 1:nPer(f)
            row = row + 1;
            [Jc,a] = segmentFit(IV_V{f}{i}, IV_J{f}{i}, edges);
            raw(row,:) = [Jc, a, diff(a)];
            y(row) = f;
            sampleIdx(row) = i;
        end
        if nargin >= 6 && ~isempty(wb) && isvalid(wb)
            waitbar(f/nCls, wb);
        end
    end

    % ----- deviations from the healthy reference means -----
    isRef = (y == 1) & (sampleIdx <= nRef);
    refMean = mean(raw(isRef,:),1,'omitnan');
    X = raw - refMean;

    names = cell(1,3*M-1);
    for k = 1:M,   names{k}   = sprintf('dJc_S%d',k);        end
    for k = 1:M,   names{M+k} = sprintf('dSlope_S%d',k);     end
    for k = 1:M-1, names{2*M+k} = sprintf('dDeltaSlope_S%d_S%d',k,k+1); end

    % ----- mean healthy reference curve (for the segmentation plot) -----
    Jp = zeros(300,nRef);
    for i = 1:nRef
        V = IV_V{1}{i};  J = IV_J{1}{i};
        Jp(:,i) = interp1(V,J,uSeg*vocOf(V,J),'linear','extrap');
    end

    LES = struct();
    LES.X = X;
    LES.y = y;
    LES.classNames = classNames(:);
    LES.sampleIdx = sampleIdx;
    LES.isReference = isRef;
    LES.isFault = (y > 1);
    LES.featureNames = names;
    LES.regionBoundaries = uReg;
    LES.segmentEdges = edges;
    LES.referenceMean = refMean;
    LES.nReference = nRef;
    LES.boundaryMode = boundaryMode;
    LES.uGrid = uSeg;
    LES.meanHealthyJ = mean(Jp,2);
end

function Voc = vocOf(V,J)
    idx = find(J <= 0, 1, 'first');
    if isempty(idx)
        Voc = V(end);
    elseif idx == 1
        Voc = NaN;
    else
        Voc = V(idx);
    end
end

function [Jc,a] = segmentFit(V,J,edges)
% Local linear fit J = a*(V - Vc) + Jc in every segment of the normalized characteristic.
    M  = numel(edges) - 1;
    Jc = nan(1,M);
    a  = nan(1,M);
    Voc = vocOf(V,J);
    if isnan(Voc), return; end
    uS = linspace(0,1,300)';
    Vg = uS*Voc;
    Jg = interp1(V,J,Vg,'linear','extrap');
    for k = 1:M
        idx = uS >= edges(k) & uS <= edges(k+1);
        if nnz(idx) < 2, continue; end
        Vc = 0.5*(edges(k)+edges(k+1))*Voc;
        pf = polyfit(Vg(idx)-Vc, Jg(idx), 1);
        a(k)  = pf(1);
        Jc(k) = pf(2);
    end
end

function plotLES29Segmentation(LES)
    f = figure('Name','LES29 segmentation','Color','w');
    ax = axes(f);
    hold(ax,'on');
    plot(ax, LES.uGrid, LES.meanHealthyJ, 'k-', 'LineWidth', 1.5);
    yl = ylim(ax);
    for k = 1:numel(LES.segmentEdges)
        plot(ax, LES.segmentEdges(k)*[1 1], yl, ':', 'Color', [0.6 0.6 0.6]);
    end
    for k = 1:numel(LES.regionBoundaries)-1
        plot(ax, LES.regionBoundaries(k)*[1 1], yl, 'r--');
    end
    xlabel(ax,'Normalized voltage u = V/V_{oc}');
    ylabel(ax,'Current density (A/cm^2)');
    title(ax,sprintf('LES29: %d segments, region boundaries %s (%s)', ...
        numel(LES.segmentEdges)-1, mat2str(LES.regionBoundaries,4), LES.boundaryMode));
    grid(ax,'on');
    hold(ax,'off');
end
