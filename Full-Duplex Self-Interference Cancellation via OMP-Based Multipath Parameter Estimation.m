% 无线全双工自干扰消除 - 基于OMP的多径参数估计
clear; clc; close all;

%% 1. 系统参数设置
N = 512;                % 采样点数
max_delay = 50;         % 最大可能延迟（离散化网格数）
true_n = 5;             % 实际多径数量 (未知，仅用于生成真实环境)
SNR = 30;               % 信噪比 (dB)
threshold = 0.02;       % 残余能量停止阈值

%% 2. 模拟真实的多径自干扰信道
% 随机生成真实多径的延迟 (离散网格上的位置) 和复增益 (包含幅度和相位)
true_delays = randperm(max_delay, true_n);
true_h = (randn(true_n, 1) + 1i*randn(true_n, 1)) / sqrt(2); % 瑞利衰落

% 构建发射信号的延迟字典矩阵 (模拟域字典)
% 这里用随机高斯序列模拟发射信号 x(t)
X_tx = (randn(N, 1) + 1i*randn(N, 1));
Dictionary = zeros(N, max_delay);
for d = 1:max_delay
    Dictionary(:, d) = circshift(X_tx, d); % 循环移位模拟延迟
end

% 生成实际接收到的自干扰信号 y(t)
y_SI = zeros(N, 1);
for k = 1:true_n
    y_SI = y_SI + true_h(k) * Dictionary(:, true_delays(k));
end

% 加入接收机热噪声
noise = (randn(N, 1) + 1i*randn(N, 1)) / sqrt(2);
noise_power = norm(y_SI)^2 / (10^(SNR/10));
y_recv = y_SI + sqrt(noise_power / norm(noise)^2) * noise;

%% 3. 基于残余能量阈值的 OMP 参数估计算法
residual = y_recv;           % 初始化残余信号
estimated_support = [];      % 估计的多径延迟位置
estimated_h = [];            % 估计的多径复增益
iteration = 0;
max_iter = 20;               % 防止死循环的最大迭代次数
err_history = zeros(max_iter, 1);
initial_energy = norm(y_recv)^2;

tic; % 记录算法运行时间
while (norm(residual)^2 / initial_energy) > threshold && iteration < max_iter
    iteration = iteration + 1;
    
    % 计算残余信号与字典中各列的内积（相关性）
    correlations = abs(Dictionary' * residual);
    
    % 找到最大相关性的索引（即估计出的当前最强多径延迟 d_i）
    [~, best_idx] = max(correlations);
    estimated_support = [estimated_support, best_idx];
    
    % 使用最小二乘法 (LS) 重新估计所有已选路径的复增益（包含幅度及相位 a_i）
    Sub_Dict = Dictionary(:, estimated_support);
    h_ls = pinv(Sub_Dict) * y_recv;
    
    % 更新残余信号
    residual = y_recv - Sub_Dict * h_ls;
    err_history(iteration) = norm(residual)^2 / initial_energy;
end
running_time = toc;

%% 4. 结果展示
fprintf('--- 自干扰消除 OMP 算法结果 ---\n');
fprintf('真实多径数量 n: %d\n', true_n);
fprintf('估计多径数量 n: %d (迭代次数: %d)\n', length(estimated_support), iteration);
fprintf('算法运行时间: %.4f 秒\n', running_time);
fprintf('最终自干扰残余能量比: %.4f\n', err_history(iteration));

figure;
plot(1:max_iter, 10*log10(err_history + 1e-10), 'b-o', 'LineWidth', 2);
grid on;
xlabel('迭代次数 (估计的多径数量 n)');
ylabel('残余自干扰能量 (dB)');
title('自干扰消除算法收敛曲线');
xlim([1, max_iter]);