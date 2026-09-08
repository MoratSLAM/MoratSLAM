%% ============================================================
%  PLOTS OF CSV PARAMETERS
%
%  For each parameter:
%       - Data
%       - Maximum: circle + dashed line
%       - Minimum: circle + dashed line
%       - Mean: red dashed line
%
%  On the Y axis:
%       - Maximum, minimum, and mean are always kept
%       - Very close regular ticks are removed
% ============================================================

clear;
close all;
clc;

%% ============================================================
%  CONFIGURATION
% ============================================================

arquivo = 'sys_stats.csv';

%% ============================================================
%  READ THE CSV
% ============================================================

dados = readtable(arquivo);

timestamp = dados.timestamp_sec;

% Time relative to the first record
tempo = timestamp - timestamp(1);

%% ============================================================
%  PARAMETERS
% ============================================================

parametros = {
    'cpu_usage_pct',  'CPU Usage (%)';
    'ram_usage_pct',  'RAM Usage (%)';
    'ram_usage_mb',   'RAM Usage (MB)';
    'cpu_temp_c',     'CPU Temperature (°C)';
    'cpu_freq_mhz',   'CPU Frequency (MHz)'
};

%% ============================================================
%  PARAMETER LOOP
% ============================================================

for i = 1:size(parametros,1)

    nome_variavel = parametros{i,1};
    nome_grafico  = parametros{i,2};

    %% ========================================================
    %  DATA
    % ========================================================

    valores = dados.(nome_variavel);

    % Remove NaN
    indices_validos = ~isnan(valores);

    t = tempo(indices_validos);
    y = valores(indices_validos);

    %% ========================================================
    %  MAXIMUM, MINIMUM, AND MEAN
    % ========================================================

    [valor_max, indice_max] = max(y);
    [valor_min, indice_min] = min(y);

    valor_media = mean(y);

    tempo_max = t(indice_max);
    tempo_min = t(indice_min);

    %% ========================================================
    %  FIGURE
    % ========================================================

    figure('Name', nome_grafico, ...
           'NumberTitle', 'off');

    hold on;
    grid on;
    box on;

    %% ========================================================
    %  DATA
    % ========================================================

    h_dados = plot(t, y, ...
        'LineWidth', 1.5);

    %% ========================================================
    %  Y-AXIS LIMITS
    % ========================================================

    valor_inferior = min(y);
    valor_superior = max(y);

    faixa = valor_superior - valor_inferior;

    % If all values are equal
    if faixa == 0

        if valor_superior == 0
            faixa = 1;
        else
            faixa = abs(valor_superior);
        end

    end

    % Y-axis margin
    margem = 0.15 * faixa;

    limite_inferior = valor_inferior - margem;
    limite_superior = valor_superior + margem;

    ylim([limite_inferior limite_superior]);

    %% ========================================================
    %  MAXIMUM LINE
    % ========================================================

    h_max_linha = yline(valor_max, '--', ...
        'LineWidth', 1.2);

    %% ========================================================
    %  MINIMUM LINE
    % ========================================================

    h_min_linha = yline(valor_min, '--', ...
        'LineWidth', 1.2);

    %% ========================================================
    %  MEAN LINE
    % ========================================================

    h_media = yline(valor_media, '--r', ...
        'LineWidth', 2);

    %% ========================================================
    %  MAXIMUM CIRCLE
    % ========================================================

    h_max = plot(tempo_max, valor_max, 'o', ...
        'MarkerSize', 9, ...
        'LineWidth', 2);

    %% ========================================================
    %  MINIMUM CIRCLE
    % ========================================================

    h_min = plot(tempo_min, valor_min, 'o', ...
        'MarkerSize', 9, ...
        'LineWidth', 2);

    %% ========================================================
    %  MATLAB AUTO TICKS
    % ========================================================

    ticks_originais = yticks;

    %% ========================================================
    %  MINIMUM DISTANCE TO CONSIDER A TICK "CLOSE"
    % ========================================================

    faixa_y = limite_superior - limite_inferior;

    % 5% of the axis range
    % Can increase to 0.08 or 0.10 if you want
    % to remove even more nearby ticks.
    distancia_minima = 0.05 * faixa_y;

    %% ========================================================
    %  REMOVE TICKS TOO CLOSE TO IMPORTANT VALUES
    % ========================================================

    valores_importantes = [ ...
        valor_min, ...
        valor_media, ...
        valor_max];

    ticks_filtrados = [];

    for k = 1:length(ticks_originais)

        tick = ticks_originais(k);

        % Check distance to minimum, mean, and maximum
        distancia_min = abs(tick - valor_min);
        distancia_media = abs(tick - valor_media);
        distancia_max = abs(tick - valor_max);

        % If the tick is far from the three values,
        % it can remain
        if distancia_min > distancia_minima && ...
           distancia_media > distancia_minima && ...
           distancia_max > distancia_minima

            ticks_filtrados(end+1) = tick;

        end

    end

    %% ========================================================
    %  ADD MINIMUM, MEAN, AND MAXIMUM
    % ========================================================

    ticks_finais = [ ...
        ticks_filtrados, ...
        valor_min, ...
        valor_media, ...
        valor_max];

    % Remove duplicates
    ticks_finais = unique(ticks_finais);

    % Sort
    ticks_finais = sort(ticks_finais);

    %% ========================================================
    %  APPLY TICKS
    % ========================================================

    yticks(ticks_finais);

    %% ========================================================
    %  TICK FORMATTING
    % ========================================================

    diferencas = [ ...
        abs(valor_max - valor_media), ...
        abs(valor_media - valor_min), ...
        abs(valor_max - valor_min)];

    menor_diferenca = min(diferencas);

    if menor_diferenca < 0.001

        formato = '%.5f';

    elseif menor_diferenca < 0.01

        formato = '%.4f';

    elseif menor_diferenca < 0.1

        formato = '%.3f';

    elseif menor_diferenca < 1

        formato = '%.2f';

    elseif menor_diferenca < 10

        formato = '%.1f';

    else

        formato = '%.0f';

    end

    ytickformat(formato);

    %% ========================================================
    %  AXES
    % ========================================================

    xlabel('Time (s)');
    ylabel(nome_grafico);

    title(nome_grafico);

    %% ========================================================
    %  LEGEND
    % ========================================================

    legend([ ...
        h_dados, ...
        h_max_linha, ...
        h_min_linha, ...
        h_media, ...
        h_max, ...
        h_min], ...
        { ...
        'Data', ...
        'Maximum', ...
        'Minimum', ...
        'Mean', ...
        'Maximum Point', ...
        'Minimum Point'}, ...
        'Location', 'best');

    %% ========================================================
    %  DISPLAY RESULTS IN THE COMMAND WINDOW
    % ========================================================

    fprintf('\n');
    fprintf('============================================================\n');
    fprintf('%s\n', nome_grafico);
    fprintf('============================================================\n');

    fprintf('Minimum value : %.6f\n', valor_min);
    fprintf('Mean value    : %.6f\n', valor_media);
    fprintf('Maximum value : %.6f\n', valor_max);

    fprintf('Minimum time  : %.6f s\n', tempo_min);
    fprintf('Maximum time  : %.6f s\n', tempo_max);

end