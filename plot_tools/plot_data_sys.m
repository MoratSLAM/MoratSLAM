%% ============================================================
%  GRAFICOS DOS PARAMETROS DO CSV
%
%  Para cada parametro:
%       - Dados
%       - Maximo: circulo + linha tracejada
%       - Minimo: circulo + linha tracejada
%       - Media: linha tracejada vermelha
%
%  No eixo Y:
%       - Maximo, minimo e media sao sempre mantidos
%       - Ticks normais muito proximos sao removidos
% ============================================================

clear;
close all;
clc;

%% ============================================================
%  CONFIGURACAO
% ============================================================

arquivo = 'sys_stats.csv';

%% ============================================================
%  LEITURA DO CSV
% ============================================================

dados = readtable(arquivo);

timestamp = dados.timestamp_sec;

% Tempo relativo ao primeiro registro
tempo = timestamp - timestamp(1);

%% ============================================================
%  PARAMETROS
% ============================================================

parametros = {
    'cpu_usage_pct',  'CPU Usage (%)';
    'ram_usage_pct',  'RAM Usage (%)';
    'ram_usage_mb',   'RAM Usage (MB)';
    'cpu_temp_c',     'Temperatura da CPU (°C)';
    'cpu_freq_mhz',   'Frequencia da CPU (MHz)'
};

%% ============================================================
%  LOOP DOS PARAMETROS
% ============================================================

for i = 1:size(parametros,1)

    nome_variavel = parametros{i,1};
    nome_grafico  = parametros{i,2};

    %% ========================================================
    %  DADOS
    % ========================================================

    valores = dados.(nome_variavel);

    % Remover NaN
    indices_validos = ~isnan(valores);

    t = tempo(indices_validos);
    y = valores(indices_validos);

    %% ========================================================
    %  MAXIMO, MINIMO E MEDIA
    % ========================================================

    [valor_max, indice_max] = max(y);
    [valor_min, indice_min] = min(y);

    valor_media = mean(y);

    tempo_max = t(indice_max);
    tempo_min = t(indice_min);

    %% ========================================================
    %  FIGURA
    % ========================================================

    figure('Name', nome_grafico, ...
           'NumberTitle', 'off');

    hold on;
    grid on;
    box on;

    %% ========================================================
    %  DADOS
    % ========================================================

    h_dados = plot(t, y, ...
        'LineWidth', 1.5);

    %% ========================================================
    %  LIMITES DO EIXO Y
    % ========================================================

    valor_inferior = min(y);
    valor_superior = max(y);

    faixa = valor_superior - valor_inferior;

    % Caso todos os valores sejam iguais
    if faixa == 0

        if valor_superior == 0
            faixa = 1;
        else
            faixa = abs(valor_superior);
        end

    end

    % Margem do eixo Y
    margem = 0.15 * faixa;

    limite_inferior = valor_inferior - margem;
    limite_superior = valor_superior + margem;

    ylim([limite_inferior limite_superior]);

    %% ========================================================
    %  LINHA DO MAXIMO
    % ========================================================

    h_max_linha = yline(valor_max, '--', ...
        'LineWidth', 1.2);

    %% ========================================================
    %  LINHA DO MINIMO
    % ========================================================

    h_min_linha = yline(valor_min, '--', ...
        'LineWidth', 1.2);

    %% ========================================================
    %  LINHA DA MEDIA
    % ========================================================

    h_media = yline(valor_media, '--r', ...
        'LineWidth', 2);

    %% ========================================================
    %  CIRCULO DO MAXIMO
    % ========================================================

    h_max = plot(tempo_max, valor_max, 'o', ...
        'MarkerSize', 9, ...
        'LineWidth', 2);

    %% ========================================================
    %  CIRCULO DO MINIMO
    % ========================================================

    h_min = plot(tempo_min, valor_min, 'o', ...
        'MarkerSize', 9, ...
        'LineWidth', 2);

    %% ========================================================
    %  TICKS AUTOMATICOS DO MATLAB
    % ========================================================

    ticks_originais = yticks;

    %% ========================================================
    %  DISTANCIA MINIMA PARA CONSIDERAR UM TICK "PROXIMO"
    % ========================================================

    faixa_y = limite_superior - limite_inferior;

    % 5% da faixa do eixo
    % Pode aumentar para 0.08 ou 0.10 caso queira
    % retirar ainda mais ticks proximos.
    distancia_minima = 0.05 * faixa_y;

    %% ========================================================
    %  REMOVER TICKS PROXIMOS DOS VALORES IMPORTANTES
    % ========================================================

    valores_importantes = [ ...
        valor_min, ...
        valor_media, ...
        valor_max];

    ticks_filtrados = [];

    for k = 1:length(ticks_originais)

        tick = ticks_originais(k);

        % Verificar distancia para minimo, media e maximo
        distancia_min = abs(tick - valor_min);
        distancia_media = abs(tick - valor_media);
        distancia_max = abs(tick - valor_max);

        % Se o tick estiver longe dos tres valores,
        % ele pode permanecer
        if distancia_min > distancia_minima && ...
           distancia_media > distancia_minima && ...
           distancia_max > distancia_minima

            ticks_filtrados(end+1) = tick;

        end

    end

    %% ========================================================
    %  ADICIONAR MINIMO, MEDIA E MAXIMO
    % ========================================================

    ticks_finais = [ ...
        ticks_filtrados, ...
        valor_min, ...
        valor_media, ...
        valor_max];

    % Remover duplicados
    ticks_finais = unique(ticks_finais);

    % Ordenar
    ticks_finais = sort(ticks_finais);

    %% ========================================================
    %  APLICAR TICKS
    % ========================================================

    yticks(ticks_finais);

    %% ========================================================
    %  FORMATACAO DOS TICKS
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
    %  EIXOS
    % ========================================================

    xlabel('Tempo (s)');
    ylabel(nome_grafico);

    title(nome_grafico);

    %% ========================================================
    %  LEGENDA
    % ========================================================

    legend([ ...
        h_dados, ...
        h_max_linha, ...
        h_min_linha, ...
        h_media, ...
        h_max, ...
        h_min], ...
        { ...
        'Dados', ...
        'Maximo', ...
        'Minimo', ...
        'Media', ...
        'Ponto Maximo', ...
        'Ponto Minimo'}, ...
        'Location', 'best');

        %% ========================================================
    %  MOSTRAR RESULTADOS NO COMMAND WINDOW
    % ========================================================

    fprintf('\n');
    fprintf('============================================================\n');
    fprintf('%s\n', nome_grafico);
    fprintf('============================================================\n');

    fprintf('Valor minimo : %.6f\n', valor_min);
    fprintf('Valor medio  : %.6f\n', valor_media);
    fprintf('Valor maximo : %.6f\n', valor_max);

    fprintf('Tempo minimo : %.6f s\n', tempo_min);
    fprintf('Tempo maximo : %.6f s\n', tempo_max);

end