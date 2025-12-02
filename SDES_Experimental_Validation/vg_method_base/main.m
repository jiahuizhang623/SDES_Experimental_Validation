%% 验证器VG算法
clear all; close all; clc;

fprintf('===============================================\n');
fprintf('       验证器VG算法 \n');
fprintf('===============================================\n\n');

%% 定义系统G
fprintf('正在初始化系统G...\n');

% 状态集合
X = [0, 1, 2, 3, 4];

% 事件集合
Sigma = {'a', 'b', 'c', 'u'};
Sigma_o = {'a', 'b', 'c'};  % 可观事件
Sigma_uo = {'u'};           % 不可观事件

% 初始状态和秘密状态
x0 = 0;
S = 3;

% 转移函数 delta: (state, event) -> next_state
delta = containers.Map();

% 状态0的转移
delta('0_a') = 2;
delta('0_u') = 1;

% 状态1的转移
delta('1_a') = 3;

% 状态2的转移
delta('2_a') = 4;
delta('2_c') = 1;

% 状态3的转移
delta('3_a') = 4;
delta('3_b') = 2;

% 状态4的转移
delta('4_a') = 4;

fprintf('系统G初始化完成！\n\n');

%% 构造验证器VG
fprintf('开始构造验证器VG...\n');
construction_start = tic;

% 初始化VG
Q = {};
f = containers.Map();

% 计算初始状态 q0 = (x0, r0, R0)
r0 = UR([x0], delta, Sigma_uo, X);
odot_r0 = simplify_relation(odot(r0, delta, Sigma_uo, X));
R0 = {odot_r0};
q0 = {x0, r0, R0};

% 将初始状态加入Q
Q{1} = q0;

fprintf('初始状态: %s\n', stateToString(q0));

% 使用队列进行广度优先搜索
queue = {q0};
visited = containers.Map();
visited(stateToString(q0)) = true;

state_count = 1;
transition_count = 0;

iteration = 0;
max_iterations = 50;

while ~isempty(queue) && iteration < max_iterations
    iteration = iteration + 1;
    current_q = queue{1};
    queue(1) = [];
    
    [x, r, R] = deal(current_q{:});
    current_state_str = stateToString(current_q);
    
    fprintf('\n=== 迭代 %d: 处理状态 %s ===\n', iteration, current_state_str);
    
    % 处理所有可能的事件
    for i = 1:length(Sigma)
        sigma = Sigma{i};
        
        % 检查从当前状态x是否可以通过sigma转移
        key = sprintf('%d_%s', x, sigma);
        if isKey(delta, key)
            next_x = delta(key);
            
            if ismember(sigma, Sigma_uo)
                % 不可观事件处理
                fprintf('  处理不可观事件 %s\n', sigma);
                next_r = r;  % r不变
                next_R = R;  % R不变
                next_q = {next_x, next_r, next_R};
                event_type = '不可观';
                
            else
                % 可观事件处理
                fprintf('  处理可观事件 %s\n', sigma);
                
                % 计算 r' = UR(Next_σ(r))
                next_sigma_set = Next_sigma(r, sigma, delta);
                next_r = UR(next_sigma_set, delta, Sigma_uo, X);
                
                % 计算 R' = {ρ ? Ξ(σ) for ρ in R} ∪ {⊙(r')}
                R_prime = {};
                
                % 第一部分: {ρ ? Ξ(σ) for ρ in R}
                Xi_sigma = compute_Xi(sigma, delta, Sigma_uo, X);
                for j = 1:length(R)
                    rho = R{j};
                    composition = simplify_relation(composition_op(rho, Xi_sigma));
                    if ~isempty(composition)
                        R_prime = add_relation_to_set(R_prime, composition);
                    end
                end
                
                % 第二部分: {⊙(r')}
                odot_r_prime = simplify_relation(odot(next_r, delta, Sigma_uo, X));
                R_prime = add_relation_to_set(R_prime, odot_r_prime);
                
                next_q = {next_x, next_r, R_prime};
                event_type = '可观';
            end
            
            
            normalized_state_str = stateToString(next_q);
            
            % 记录转移
            from_key = stateToString(current_q);
            to_key = normalized_state_str;
            transition_key = sprintf('f(%s, %s)', from_key, sigma);
            
            % 只有当转移尚未定义时才记录
            if ~isKey(f, transition_key)
                f(transition_key) = next_q;
                transition_count = transition_count + 1;
                fprintf('  %s: %s -> %s\n', event_type, sigma, to_key);
            end
            
            % 如果新状态未被访问，加入队列
            if ~isKey(visited, normalized_state_str)
                visited(normalized_state_str) = true;
                state_count = state_count + 1;
                Q{end+1} = next_q;
                queue{end+1} = next_q;
                fprintf('  *** 发现新状态: %s\n', to_key);
            end
        end
    end
end

construction_time = toc(construction_start);

%% 显示详细结果
fprintf('\n\n===============================================\n');
fprintf('           构造完成！\n');
fprintf('===============================================\n\n');

fprintf('系统G信息:\n');
fprintf('  状态集合: '); fprintf('%d ', X); fprintf('\n');
fprintf('  事件集合: '); fprintf('%s ', Sigma{:}); fprintf('\n');
fprintf('  可观事件: '); fprintf('%s ', Sigma_o{:}); fprintf('\n');
fprintf('  不可观事件: '); fprintf('%s ', Sigma_uo{:}); fprintf('\n');
fprintf('  初始状态: %d\n', x0);
fprintf('  秘密状态: %d\n', S);

fprintf('\n验证器VG信息:\n');
fprintf('  时间: %.4f 秒\n', construction_time);
fprintf('  状态数量: %d\n', length(Q));
fprintf('  转移数量: %d\n', transition_count);
fprintf('  初始状态: %s\n', stateToString(q0));

fprintf('\n=== VG状态详细列表 ===\n');
for i = 1:length(Q)
    q = Q{i};
    fprintf('\nq%d: %s\n', i-1, stateToString(q));
end

fprintf('\n=== VG转移函数 ===\n');
keys = f.keys;
for i = 1:length(keys)
    key = keys{i};
    value = f(key);
    fprintf('  %s = %s\n', key, stateToString(value));
end

fprintf('\n===============================================\n');
fprintf('           程序执行完毕\n');
fprintf('===============================================\n');



% UR函数 - 不可观可达
function r_set = UR(r, delta, Sigma_uo, X)
    r_set = r;
    queue = r;
    visited = false(1, max(X)+1);
    
    for i = 1:length(queue)
        if queue(i) <= max(X)
            visited(queue(i)+1) = true;
        end
    end
    
    while ~isempty(queue)
        current_state = queue(1);
        queue(1) = [];
        
        % 检查所有不可观事件
        for i = 1:length(Sigma_uo)
            sigma = Sigma_uo{i};
            key = sprintf('%d_%s', current_state, sigma);
            
            if isKey(delta, key)
                next_state = delta(key);
                
                if next_state <= max(X) && ~visited(next_state+1)
                    visited(next_state+1) = true;
                    r_set = [r_set, next_state];
                    queue = [queue, next_state];
                end
            end
        end
    end
    r_set = unique(r_set);
end

% Next_sigma函数 - 可观转移
function next_set = Next_sigma(r, sigma, delta)
    next_set = [];
    
    for i = 1:length(r)
        state = r(i);
        key = sprintf('%d_%s', state, sigma);
        
        if isKey(delta, key)
            next_state = delta(key);
            next_set = [next_set, next_state];
        end
    end
    next_set = unique(next_set);
end

% odot函数
function odot_set = odot(r, delta, Sigma_uo, X)
    odot_set = {};
    
    for i = 1:length(r)
        state1 = r(i);
        % 计算从state1不可观可达的所有状态
        reachable = UR([state1], delta, Sigma_uo, X);
        
        for j = 1:length(reachable)
            state2 = reachable(j);
            odot_set{end+1} = [state1, state2];
        end
    end
end

% 计算Xi(σ) 
function Xi_set = compute_Xi(sigma, delta, Sigma_uo, X)
    Xi_set = {};
    
    for start_state = X
        % 直接转移
        key_direct = sprintf('%d_%s', start_state, sigma);
        if isKey(delta, key_direct)
            next_state = delta(key_direct);
            Xi_set{end+1} = [start_state, next_state];
        end
        
        % 通过不可观事件后的转移
        ur_start = UR([start_state], delta, Sigma_uo, X);
        for intermediate_state = ur_start
            key_indirect = sprintf('%d_%s', intermediate_state, sigma);
            if isKey(delta, key_indirect)
                next_state = delta(key_indirect);
                pair = [start_state, next_state];
                % 检查是否已存在
                found = false;
                for k = 1:length(Xi_set)
                    if isequal(Xi_set{k}, pair)
                        found = true;
                        break;
                    end
                end
                if ~found
                    Xi_set{end+1} = pair;
                end
            end
        end
    end
end

% 复合操作 ρ1 ? ρ2
function composition = composition_op(rho1, rho2)
    composition = {};
    
    if isempty(rho1) || isempty(rho2)
        return;
    end
    
    for i = 1:length(rho1)
        pair1 = rho1{i};
        x1 = pair1(1);
        x2 = pair1(2);
        
        for j = 1:length(rho2)
            pair2 = rho2{j};
            if pair2(1) == x2
                new_pair = [x1, pair2(2)];
                % 检查是否已存在
                found = false;
                for k = 1:length(composition)
                    if isequal(composition{k}, new_pair)
                        found = true;
                        break;
                    end
                end
                if ~found
                    composition{end+1} = new_pair;
                end
            end
        end
    end
end


function simplified = simplify_relation(relation)
    if isempty(relation)
        simplified = {};
        return;
    end
    
    pairs_matrix = [];
    for i = 1:length(relation)
        pairs_matrix = [pairs_matrix; relation{i}];
    end
    
   
    pairs_matrix = unique(pairs_matrix, 'rows', 'stable');
    
    % 转换回cell数组
    simplified = {};
    for i = 1:size(pairs_matrix, 1)
        simplified{end+1} = pairs_matrix(i, :);
    end
end


function new_set = add_relation_to_set(R_set, new_relation)
    new_set = R_set;
    
    if isempty(new_relation)
        return;
    end
    
    % 检查新关系是否已经存在于集合中
    found = false;
    for i = 1:length(R_set)
        if are_relations_equal(R_set{i}, new_relation)
            found = true;
            break;
        end
    end
    
    if ~found
        new_set{end+1} = new_relation;
    end
end

% 检查两个关系是否相等
function equal = are_relations_equal(rel1, rel2)
    if length(rel1) ~= length(rel2)
        equal = false;
        return;
    end
    
    % 转换为矩阵比较
    mat1 = [];
    for i = 1:length(rel1)
        mat1 = [mat1; rel1{i}];
    end
    mat1 = sortrows(mat1);
    
    mat2 = [];
    for i = 1:length(rel2)
        mat2 = [mat2; rel2{i}];
    end
    mat2 = sortrows(mat2);
    
    equal = isequal(mat1, mat2);
end

% 状态转字符串函数 - 规范化表示
function str = stateToString(q)
    if length(q) == 3
        x = q{1};
        r = q{2};
        R = q{3};
        
        % 对r排序以确保一致性
        r_sorted = sort(r);
        
        % 格式化r
        r_str = '{';
        for i = 1:length(r_sorted)
            r_str = [r_str, num2str(r_sorted(i))];
            if i < length(r_sorted)
                r_str = [r_str, ','];
            end
        end
        r_str = [r_str, '}'];
        
        % 对R中的每个关系排序并去重
        R_sorted = {};
        for i = 1:length(R)
            rho = R{i};
           
            rho_simplified = simplify_relation(rho);
            if ~isempty(rho_simplified)
                % 转换为矩阵并排序
                pairs_matrix = [];
                for j = 1:length(rho_simplified)
                    pairs_matrix = [pairs_matrix; rho_simplified{j}];
                end
                pairs_matrix = sortrows(pairs_matrix);
                rho_sorted = {};
                for j = 1:size(pairs_matrix, 1)
                    rho_sorted{end+1} = pairs_matrix(j, :);
                end
                R_sorted{end+1} = rho_sorted;
            end
        end
        
        % 对R集合本身去重
        R_final = {};
        for i = 1:length(R_sorted)
            found = false;
            for j = 1:length(R_final)
                if are_relations_equal(R_sorted{i}, R_final{j})
                    found = true;
                    break;
                end
            end
            if ~found
                R_final{end+1} = R_sorted{i};
            end
        end
        
        % 格式化R
        R_str = '{';
        for i = 1:length(R_final)
            rho = R_final{i};
            R_str = [R_str, '{'];
            for j = 1:length(rho)
                pair = rho{j};
                R_str = [R_str, sprintf('(%d,%d)', pair(1), pair(2))];
                if j < length(rho)
                    R_str = [R_str, ','];
                end
            end
            R_str = [R_str, '}'];
            if i < length(R_final)
                R_str = [R_str, ','];
            end
        end
        R_str = [R_str, '}'];
        
        str = sprintf('(%d, %s, %s)', x, r_str, R_str);
    else
        str = 'Invalid state';
    end
end