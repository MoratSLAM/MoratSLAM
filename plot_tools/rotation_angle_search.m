%% ============================================================
%  ENCONTRAR MELHOR ÂNGULO DE ROTAÇÃO - RATSLAM x GPS
%
%  O código:
%
%  1 - Carrega o GPS
%  2 - Carrega o nodes.csv
%  3 - Descobre o MAIOR valor de node_count
%  4 - Utiliza SOMENTE os nodes que possuem esse node_count
%  5 - Utiliza somente x e y desses nodes
%  6 - Procura o melhor ângulo para rotacionar o RatSLAM
%
%  IMPORTANTE:
%
%  NÃO é realizado alinhamento por translação.
%  NÃO é gerado mapa alinhado.
%  O objetivo é APENAS descobrir o melhor ângulo.
%
% ============================================================

clear;
clc;
close all;


%% ============================================================
% 1. CONFIGURAÇÕES
% ============================================================

% Arquivos
GPS_FILE   = 'gps.csv';
NODES_FILE = 'nodes_odom.csv';


%% ============================================================
% 2. CARREGAR OS CSVs
% ============================================================

gps   = readtable(GPS_FILE);
nodes = readtable(NODES_FILE);


%% ============================================================
% 3. VERIFICAR SE AS COLUNAS NECESSÁRIAS EXISTEM
% ============================================================

% GPS
if ~ismember('latitude', gps.Properties.VariableNames)
    error('A coluna "latitude" não existe no arquivo gps.csv.');
end

if ~ismember('longitude', gps.Properties.VariableNames)
    error('A coluna "longitude" não existe no arquivo gps.csv.');
end

if ~ismember('altitude', gps.Properties.VariableNames)
    error('A coluna "altitude" não existe no arquivo gps.csv.');
end


% RatSLAM
if ~ismember('node_count', nodes.Properties.VariableNames)
    error('A coluna "node_count" não existe no arquivo nodes.csv.');
end

if ~ismember('x', nodes.Properties.VariableNames)
    error('A coluna "x" não existe no arquivo nodes.csv.');
end

if ~ismember('y', nodes.Properties.VariableNames)
    error('A coluna "y" não existe no arquivo nodes.csv.');
end


%% ============================================================
% 4. EXTRAIR DADOS DO GPS
% ============================================================

latitude  = gps.latitude;
longitude = gps.longitude;
altitude  = gps.altitude;


%% ============================================================
% 5. REMOVER LEITURAS GPS INVÁLIDAS
% ============================================================

valid_gps = ~isnan(latitude) & ...
            ~isnan(longitude) & ...
            ~isnan(altitude);

latitude  = latitude(valid_gps);
longitude = longitude(valid_gps);
altitude  = altitude(valid_gps);


% Verificar se existem dados
if isempty(latitude)
    error('Não existem dados GPS válidos.');
end


%% ============================================================
% 6. CONVERTER GPS PARA COORDENADAS LOCAIS
%
% A primeira posição GPS será considerada como (0,0).
% ============================================================

lat0 = latitude(1);
lon0 = longitude(1);

% Raio aproximado da Terra [m]
R = 6378137;

gps_x = deg2rad(longitude - lon0) .* ...
        R .* ...
        cos(deg2rad(lat0));

gps_y = deg2rad(latitude - lat0) .* R;


%% ============================================================
% 7. DESCOBRIR O ÚLTIMO node_count
%
% O "último mapa" será definido pelo MAIOR valor de
% node_count existente no arquivo nodes.csv.
% ============================================================

node_count = nodes.node_count;

% Remover possíveis NaN
valid_node_count = ~isnan(node_count);

if ~any(valid_node_count)
    error('Não existem valores válidos de node_count no arquivo nodes.csv.');
end

% Maior node_count existente
ultimo_node_count = max(node_count(valid_node_count));


%% ============================================================
% 8. SELECIONAR SOMENTE O ÚLTIMO node_count
%
% Serão utilizados SOMENTE os x e y das linhas cujo
% node_count seja igual ao maior node_count encontrado.
% ============================================================

selecionados = nodes.node_count == ultimo_node_count;


% Extrair x e y
node_x = nodes.x(selecionados);
node_y = nodes.y(selecionados);


%% ============================================================
% 9. REMOVER NaN DOS NODES RATSLAM
% ============================================================

valid_nodes = ~isnan(node_x) & ...
              ~isnan(node_y);

node_x = node_x(valid_nodes);
node_y = node_y(valid_nodes);


%% ============================================================
% 10. VERIFICAR SE EXISTEM NODES
% ============================================================

if isempty(node_x)
    error(['Nenhum node válido foi encontrado para ' ...
           'node_count = %g.'], ultimo_node_count);
end


%% ============================================================
% 11. PREPARAR OS DADOS PARA ALINHAMENTO
% ============================================================

GPS = [gps_x(:), gps_y(:)];

RAT = [node_x(:), node_y(:)];


%% ============================================================
% 12. CENTRALIZAR OS DOIS MAPAS
%
% A centralização é utilizada SOMENTE para encontrar
% a melhor rotação.
%
% Não é aplicado esse deslocamento no resultado final.
% ============================================================

gps_center = mean(GPS, 1);
rat_center = mean(RAT, 1);

GPS_centered = GPS - gps_center;
RAT_centered = RAT - rat_center;


%% ============================================================
% 13. FUNÇÃO DE ERRO
%
% Para cada ângulo:
%
%   1. Rotaciona o RatSLAM
%   2. Para cada node RatSLAM, encontra o GPS mais próximo
%   3. Calcula o erro
%
% O menor erro determina o melhor ângulo.
% ============================================================

objective = @(theta) alignmentError( ...
    theta, ...
    RAT_centered, ...
    GPS_centered);


%% ============================================================
% 14. VARREDURA INICIAL DE ÂNGULOS
%
% -180° até +180°
%
% 721 pontos:
% aproximadamente 0,5° entre cada avaliação.
% ============================================================

theta_range = linspace(-pi, pi, 721);

errors = zeros(size(theta_range));


for i = 1:length(theta_range)

    errors(i) = objective(theta_range(i));

end


%% ============================================================
% 15. ENCONTRAR O MELHOR ÂNGULO INICIAL
% ============================================================

[min_error_initial, index] = min(errors);

theta_initial = theta_range(index);


%% ============================================================
% 16. REFINAR O ÂNGULO
% ============================================================

options = optimset('Display', 'off');

theta_opt = fminsearch( ...
    objective, ...
    theta_initial, ...
    options);


%% ============================================================
% 17. CALCULAR O ERRO FINAL
% ============================================================

final_error = objective(theta_opt);


%% ============================================================
% 18. CONVERTER O ÂNGULO PARA GRAUS
% ============================================================

theta_initial_deg = rad2deg(theta_initial);
theta_opt_deg     = rad2deg(theta_opt);


%% ============================================================
% 19. MOSTRAR RESULTADOS
% ============================================================

fprintf('\n');
fprintf('====================================================\n');
fprintf('          MELHOR ÂNGULO DE ROTAÇÃO RATSLAM\n');
fprintf('====================================================\n');

fprintf('\n');

fprintf('Último node_count encontrado : %g\n', ...
    ultimo_node_count);

fprintf('Nodes RatSLAM utilizados     : %d\n', ...
    length(node_x));

fprintf('Pontos GPS utilizados        : %d\n', ...
    length(gps_x));

fprintf('\n');

fprintf('Ângulo inicial da busca      : %.6f graus\n', ...
    theta_initial_deg);

fprintf('Melhor ângulo encontrado     : %.6f graus\n', ...
    theta_opt_deg);

fprintf('Erro da busca inicial        : %.6f\n', ...
    min_error_initial);

fprintf('Erro final                    : %.6f m²\n', ...
    final_error);

fprintf('\n');

fprintf('====================================================\n');


%% ============================================================
% 20. FUNÇÃO DE ERRO
% ============================================================

function error_value = alignmentError(theta, RAT, GPS)

    % ---------------------------------------------------------
    % Matriz de rotação
    % ---------------------------------------------------------

    R = [cos(theta), -sin(theta);
         sin(theta),  cos(theta)];


    % ---------------------------------------------------------
    % Rotacionar RatSLAM
    % ---------------------------------------------------------

    RAT_rotated = (R * RAT')';


    % ---------------------------------------------------------
    % Distância de cada node RatSLAM até o GPS mais próximo
    % ---------------------------------------------------------

    distances = zeros(size(RAT_rotated, 1), 1);


    for k = 1:size(RAT_rotated, 1)

        dx = GPS(:,1) - RAT_rotated(k,1);
        dy = GPS(:,2) - RAT_rotated(k,2);

        distance = sqrt(dx.^2 + dy.^2);

        distances(k) = min(distance);

    end


    % ---------------------------------------------------------
    % Erro médio quadrático
    % ---------------------------------------------------------

    error_value = mean(distances.^2);

end