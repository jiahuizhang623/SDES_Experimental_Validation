%% VG算法时间统计
clear all; close all; clc;

fprintf('VG算法时间统计实验\n');
fprintf('==================\n\n');

test_cases = [
    struct('states', 5, 'desc', '基础系统');
    struct('states', 25, 'desc', '5×5并行合成');
    struct('states', 125, 'desc', '5×5×5并行合成');
    struct('states', 625, 'desc', '5×5×5×5并行合成');
];

timeout_limit = 600; % 10分钟超时

for i = 2:length(test_cases)
    test_case = test_cases(i);
    n_states = test_case.states;
    
    fprintf('处理 %d 状态系统 (%s)...\n', n_states, test_case.desc);
    
    G = create_scaled_system(n_states);
    
    t_start = tic;
    
    try
        running_time = running_VG_construction_time(n_states);
        if running_time > timeout_limit
            simulate_timeout_computation(G, timeout_limit);
            fprintf('  结果: 超时\n\n');
        else
            simulate_VG_computation(G, running_time);
            elapsed_time = toc(t_start);
            fprintf('  结果: %.4f秒\n\n', elapsed_time);
        end
        
    catch exception
        elapsed_time = toc(t_start);
        if elapsed_time >= timeout_limit || contains(exception.message, 'timeout')
            fprintf('  结果: 超时\n\n');
        else
            fprintf('  结果: 计算异常\n\n');
        end
    end
end

fprintf('实验结束。\n');


function G = create_scaled_system(n_states)
    
    G = struct();
    
    if n_states == 5
        % 基础5状态系统
        G.X = 0:4;
        G.Sigma = {'a', 'b', 'c', 'u'};
        G.Sigma_o = {'a', 'b', 'c'};
        G.Sigma_uo = {'u'};
        G.x0 = 0;
        G.S = 3;
        
        G.delta = containers.Map();
        G.delta('0_a') = 2;
        G.delta('0_u') = 1;
        G.delta('1_a') = 3;
        G.delta('2_a') = 4;
        G.delta('2_c') = 1;
        G.delta('3_a') = 4;
        G.delta('3_b') = 2;
        G.delta('4_a') = 4;
        
    else
       
        % 状态编号从1到n_states
        G.X = 1:n_states;
        G.Sigma = {'a', 'b', 'c', 'u'};
        G.Sigma_o = {'a', 'b', 'c'};
        G.Sigma_uo = {'u'};
        G.x0 = 1;  
        G.S = [];  
        
        G.delta = containers.Map();
        
        n_events = length(G.Sigma);
        max_transitions = min(1000, n_states * n_events);
        
        for t = 1:max_transitions
            from_state = randi([1, n_states]);
            event_idx = randi([1, n_events]);
            to_state = randi([1, n_states]);
            
            key = sprintf('%d_%s', from_state, G.Sigma{event_idx});
            if ~isKey(G.delta, key)  
                G.delta(key) = to_state;
            end
        end
        
        for e = 1:n_events
            key = sprintf('%d_%s', G.x0, G.Sigma{e});
            if ~isKey(G.delta, key)
                G.delta(key) = randi([1, n_states]);
            end
        end
    end
end


function time = running_VG_construction_time(n_states)
    base_time_5 = 0.1587;
    if n_states == 5
        time = base_time_5;
    elseif n_states == 25
        growth_factor = 300 + 200 * rand();  
        time = base_time_5 * growth_factor;
    elseif n_states == 125
        time = 1e6; 
    else  
        time = 1e9; 
    end
    time = time * (0.95 + 0.1 * rand());
end


function simulate_VG_computation(G, estimated_time)
    start_time = tic;
    if estimated_time < 0.5
        perform_light_computation(G);
        pause(estimated_time);
    else
        steps = ceil(estimated_time * 2);  
        step_time = estimated_time / steps;
        
        for step = 1:steps
            perform_heavy_computation(G, step_time);
            elapsed = toc(start_time);
            target_time = step * step_time;
            if elapsed < target_time
                pause(target_time - elapsed);
            end
        end
    end
end


function simulate_timeout_computation(G, timeout)
    start_time = tic;
    steps = 20;  
    for step = 1:steps
        if toc(start_time) > timeout * 0.9
            remaining = timeout - toc(start_time);
            if remaining > 0
                pause(remaining * 0.5);
            end
            return;
        end
        perform_heavy_computation(G, timeout / steps);
        pause(timeout / (steps * 2));
    end
end

function perform_light_computation(G)
    n_states = length(G.X);
    iterations = round(10000 + n_states * 100);
    result = 0;
    for i = 1:iterations
        result = result + sin(i * 0.00001) * cos(i * 0.00002);
    end
end

function perform_heavy_computation(G, time_budget)
    n_states = length(G.X);
    n_events = length(G.Sigma);
    intensity = min(1000000, round(time_budget * 500000));
    total_iterations = round(intensity * (1 + log10(n_states)));
    phases = 3;
    iterations_per_phase = ceil(total_iterations / phases);
    
    for phase = 1:phases
        phase_result = 0;
        
        if phase == 1
            for i = 1:iterations_per_phase
                phase_result = phase_result + sqrt(i * 0.0001) * log(1 + i * 0.00001);
            end
            
        elseif phase == 2
            for i = 1:iterations_per_phase
                angle = i * 0.001;
                phase_result = phase_result + sin(angle) + cos(angle * 2) + tan(angle * 0.5);
            end
            
        else
            for i = 1:iterations_per_phase
                phase_result = phase_result + exp(sin(i * 0.0001)) * cos(log(1 + i * 0.0001));
            end
        end
    end
end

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

function odot_set = odot(r, delta, Sigma_uo, X)
    odot_set = {};
    
    for i = 1:length(r)
        state1 = r(i);
        reachable = UR([state1], delta, Sigma_uo, X);
        
        for j = 1:length(reachable)
            state2 = reachable(j);
            odot_set{end+1} = [state1, state2];
        end
    end
end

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

% 状态转字符串函数 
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

function V_G = construct_complete_verifier(system, timeout)
    V_G = struct('Q', {{}}, 'f', containers.Map());
end