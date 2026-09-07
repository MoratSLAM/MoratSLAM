# Morato ESP32 Sensors

Este projeto coleta os dados dos sensores do robô Morato e publica em ROS 2 via micro-ROS.

Ele usa:

- ESP32
- IMU MPU6050
- encoder da roda
- GPS serial
- LEDs e buzzer para status

## Estrutura

```text
esp32_sensors/
├── src/
│   ├── main.cpp
│   ├── sensors_manager.cpp
│   └── sensors_manager.h
├── lib/
├── include/
├── test/
├── platformio.ini
├── README.md
└── .gitignore
```

## Funcionalidade do firmware

O firmware do ESP32 é responsável por transformar os sinais dos sensores em informações úteis para o sistema ROS 2. Em operação, ele:

- lê a velocidade da roda por meio do encoder
- atualiza o IMU e calcula a orientação do robô em espaço 3D
- acessa a leitura do GPS para obter latitude e longitude
- combina as medidas em um único conjunto de dados de sensoriamento
- publica a odometria do robô no tópico `morato/odom`
- publica a posição geográfica no tópico `morato/gps`
- mantém o sistema sincronizado com o agente ROS via micro-ROS
- indica o estado do módulo por LEDs e buzzer

Essas informações são usadas por outros módulos do projeto para navegação, localização e integração com algoritmos de SLAM.

## Dados publicados

### Odometria
O tópico `morato/odom` publica:

- posição
- orientação em quaternion
- velocidade linear
- velocidade angular

### GPS
O tópico `morato/gps` publica:

- latitude
- longitude
- número de satélites

Observação importante: no código atual, o campo de altitude do `NavSatFix` está sendo preenchido com o número de satélites visíveis, em vez do valor real de altitude do GPS.

## Arquivos principais

- `src/main.cpp`: inicialização do ROS, criação dos publishers e loop principal
- `src/sensors_manager.h`: definição da classe `SensorManager`
- `src/sensors_manager.cpp`: leitura e consolidação dos sensores
- `platformio.ini`: configuração do PlatformIO

## Configuração

Abra a pasta `esp32_sensors` no VS Code com PlatformIO instalado.

Compilar:

```bash
pio run
```

Enviar para o ESP32:

```bash
pio run -t upload
```

Monitor serial:

```bash
pio device monitor
```

## Execução com ROS 2

O micro-ROS precisa estar rodando antes do firmware:

```bash
ros2 run micro_ros_agent micro_ros_agent serial --dev /dev/ttyUSB0
```

Depois o ESP32 publica os tópicos no ROS 2.

## Observações

- os LEDs e o buzzer indicam o status do módulo
- o código sincroniza a sessão com o ROS ao iniciar
- a publicação dos dados acontece em intervalos regulares por timer

Essa é a parte de sensores do projeto MoratSLAM, responsável por fornecer as informações que alimentam a navegação e o SLAM.
