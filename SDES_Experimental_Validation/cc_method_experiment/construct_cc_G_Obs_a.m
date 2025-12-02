function cc_a = construct_cc_G_Obs_a(transitions, Obs_a_G, observable_events, unobservable_events, Q_l, Cc_G_Obs, secret_states)
%% 构造 Cc(G, Obs_a(G))
% 输入:
%   transitions - 系统G的转移矩阵 [源状态, 事件(cell), 目标状态]
%   Obs_a_G - 增强观察器
%   observable_events - 可观事件列表
%   unobservable_events - 不可观事件列表
%   Q_l - Q^l状态集合
%   Cc_G_Obs - Cc(G, Obs(G))结果
%   secret_states - 秘密状态
% 输出:
%   cc_a - 并发组合结构体

    cc_a.states = {};
    cc_a.initial = {};
    cc_a.events = {};
    cc_a.delta = containers.Map();
    
    % 事件集定义
    for i = 1:length(observable_events)
        event_str = sprintf('(%s,%s)', observable_events{i}, observable_events{i});
        cc_a.events{end+1} = event_str;
    end
    
    for i = 1:length(unobservable_events)
        event_str = sprintf('(%s,epsilon)', unobservable_events{i});
        cc_a.events{end+1} = event_str;
    end
    
    % 初始状态: X_{0,a} = ∪_{(x,e)∈Q^l} {N_r(x,e)}
    for i = 1:length(Q_l)
        state_str = Q_l{i};
        tokens = strsplit(state_str(2:end-1), ',');
        x = str2double(tokens{1});
        e_str = strjoin(tokens(2:end), ',');
        e = eval(e_str);
        
        % 计算 N_r(x,e) = (x, e\S)
        e_without_S = setdiff(e, secret_states);
        if ~isempty(e_without_S)
            initial_state_str = sprintf('(%d,%s)', x, mat2str(e_without_S));
            cc_a.initial{end+1} = initial_state_str;
        end
    end
    
    % 去重初始状态
    if ~isempty(cc_a.initial)
        cc_a.initial = unique(cc_a.initial);
    else
        cc_a.initial = {};
    end
    
    fprintf('    Cc(G, Obs_a(G))初始状态: %s\n', strjoin(cc_a.initial, ', '));
    
    queue = cc_a.initial;
    visited = cc_a.initial;
    
    while ~isempty(queue)
        current_state_str = queue{1};
        queue(1) = [];
        
        cc_a.states{end+1} = current_state_str;
        
        tokens = strsplit(current_state_str(2:end-1), ',');
        x1 = str2double(tokens{1});
        e1_str = strjoin(tokens(2:end), ',');
        e1 = eval(e1_str);
        
        % 处理可观事件
        for i = 1:length(observable_events)
            sigma = observable_events{i};
            event_str = sprintf('(%s,%s)', sigma, sigma);
            
            next_x1 = [];
            for k = 1:size(transitions, 1)
                % 处理cell数组格式的事件
                if iscell(transitions(k,2))
                    current_event = transitions{k,2};
                else
                    current_event = transitions(k,2);
                end
                
                % 使用isequal进行字符串比较
                if transitions(k,1) == x1 && isequal(current_event, sigma)
                    next_x1 = [next_x1, transitions(k,3)];
                end
            end
            
            if ~isempty(next_x1)
                % 在Obs_a_G中查找转移
                key_found = false;
                next_e1 = [];
                keys_obs = Obs_a_G.delta.keys;
                for j = 1:length(keys_obs)
                    key_parts = strsplit(keys_obs{j}, '_');
                    if length(key_parts) >= 2
                        source_state_str = key_parts{1};
                        event_obs = key_parts{2};
                        
                        if isequal(event_obs, sigma)
                            source_state = eval(source_state_str);
                            if isequal(sort(source_state), sort(e1))
                                next_e1 = Obs_a_G.delta(keys_obs{j});
                                key_found = true;
                                break;
                            end
                        end
                    end
                end
                
                if key_found
                    for x_next = unique(next_x1)
                        next_state_str = sprintf('(%d,%s)', x_next, mat2str(next_e1));
                        
                        delta_key = sprintf('%s_%s', current_state_str, event_str);
                        if isKey(cc_a.delta, delta_key)
                            current_next = cc_a.delta(delta_key);
                            cc_a.delta(delta_key) = unique([current_next, {next_state_str}]);
                        else
                            cc_a.delta(delta_key) = {next_state_str};
                        end
                        
                        if ~ismember(next_state_str, visited)
                            visited{end+1} = next_state_str;
                            queue{end+1} = next_state_str;
                        end
                    end
                end
            end
        end
        
        % 处理不可观事件
        for i = 1:length(unobservable_events)
            sigma = unobservable_events{i};
            event_str = sprintf('(%s,epsilon)', sigma);
            
            next_x1 = [];
            for k = 1:size(transitions, 1)
                % 处理cell数组格式的事件
                if iscell(transitions(k,2))
                    current_event = transitions{k,2};
                else
                    current_event = transitions(k,2);
                end
                
                % 使用isequal进行字符串比较
                if transitions(k,1) == x1 && isequal(current_event, sigma)
                    next_x1 = [next_x1, transitions(k,3)];
                end
            end
            
            if ~isempty(next_x1)
                for x_next = unique(next_x1)
                    % Obs_a_G状态不变
                    next_state_str = sprintf('(%d,%s)', x_next, mat2str(e1));
                    
                    delta_key = sprintf('%s_%s', current_state_str, event_str);
                    if isKey(cc_a.delta, delta_key)
                        current_next = cc_a.delta(delta_key);
                        cc_a.delta(delta_key) = unique([current_next, {next_state_str}]);
                    else
                        cc_a.delta(delta_key) = {next_state_str};
                    end
                    
                    if ~ismember(next_state_str, visited)
                        visited{end+1} = next_state_str;
                        queue{end+1} = next_state_str;
                    end
                end
            end
        end
    end
    
    fprintf('    Cc(G, Obs_a(G))状态总数: %d\n', length(cc_a.states));
end