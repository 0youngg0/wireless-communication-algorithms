% 无人机集群 - 基于适应度的隐式簇首选举
clear; clc; close all;

%% 1. 集群参数初始化
N_uav = 20;                     % 簇内无人机数量
area_size = 1000;               % 区域大小 (m)
pos = area_size * rand(N_uav, 2); % 随机生成位置

% 随机生成剩余能量 (0~100%) 和 计算能力权重 (0.5~1.5)
energy = 50 + 50 * rand(N_uav, 1); 
compute_cap = 0.5 + rand(N_uav, 1);

%% 2. 适应度 (Fitness) 计算
% 适应度公式: F_i = alpha * 能量 + beta * 计算能力 - gamma * 距中心距离
% 为简化，假设簇中心为所有节点的几何中心
center = mean(pos);
dist_to_center = sqrt(sum((pos - repmat(center, N_uav, 1)).^2, 2));

alpha = 0.5; beta = 30; gamma = 0.1;
fitness = alpha * energy + beta * compute_cap - gamma * dist_to_center;
% 确保适应度为正
fitness = fitness - min(fitness) + 1; 

%% 3. 初始状态：确定当前簇首和后备簇首
[sorted_fitness, sort_idx] = sort(fitness, 'descend');
current_CH = sort_idx(1);       % 现任簇首
backup_CH = sort_idx(2);        % 体型最大的“雌鱼” (后备簇首)

fprintf('--- 初始状态 ---\n');
fprintf('现任簇首 ID: %d (适应度: %.2f)\n', current_CH, fitness(current_CH));
fprintf('后备簇首 ID: %d (适应度: %.2f)\n', backup_CH, fitness(backup_CH));

%% 4. 突发事件：簇首损毁，触发选举机制
fprintf('\n[事件] 现任簇首 ID %d 发生故障损毁！\n', current_CH);

% 模拟所有存活节点设置退避定时器 T_i = k / F_i
k_timer = 1000; 
alive_nodes = sort_idx(2:end); % 剔除损毁的现任簇首
timers = k_timer ./ fitness(alive_nodes);

% 寻找最先超时（定时器最小）的节点
[min_timer, winner_idx] = min(timers);
new_CH = alive_nodes(winner_idx);

fprintf('\n--- 选举结果 ---\n');
fprintf('各节点避免冲突定时器竞争...\n');
fprintf('新当选簇首 ID: %d\n', new_CH);
fprintf('产生交互信息量: 1 条 (新簇首广播 CH_CLAIM)\n');
fprintf('选举耗时: %.2f ms\n', min_timer);

% 验证生物机理：新簇首是否为原后备簇首
if new_CH == backup_CH
    fprintf('机制验证成功：种群中适应度最高的节点（原后备簇首）成功接管！\n');
end

%% 5. 拓扑可视化
figure;
hold on; grid on;
% 绘制普通成员
scatter(pos(alive_nodes, 1), pos(alive_nodes, 2), 50, 'b', 'filled');
% 绘制损毁的原簇首
scatter(pos(current_CH, 1), pos(current_CH, 2), 100, 'k', 'x', 'LineWidth', 2);
% 绘制新上任的簇首
scatter(pos(new_CH, 1), pos(new_CH, 2), 150, 'r', 'p', 'filled');

legend('普通无人机成员', '损毁的原簇首', '新当选簇首 (原后备)', 'Location', 'best');
title('无人机集群簇首故障转移与选举拓扑');
xlabel('X (m)'); ylabel('Y (m)');
text(pos(new_CH,1)+20, pos(new_CH,2)+20, '新簇首 (Leader)', 'Color', 'r');
hold off;