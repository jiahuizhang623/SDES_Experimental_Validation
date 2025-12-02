function cc = construct_cc_G_Obs(transitions, Obs_G, observable_events, unobservable_events, initial_states)
%% 构造 Cc(G, Obs(G))
% 输入:
%   transitions - 系统G的转移矩阵 [源状态, 事件(字符矩阵), 目标状态]
%   Obs_G - 系统G的观察器
%   observable_events - 可观事件列表
%   unobservable_events - 不可观事件列表
%   initial_states - 初始状态
% 输出:
%   cc - 并发组合结构体

    cc.states = {};
    cc.initial = {};
    cc.events = {};
    cc.delta = containers.Map();
    
    % 事件集定义
    % Σ^{o,cc} = {(σ, σ') | σ ∈ Σ?? ∧ σ' ∈ Σ? ∧ P(σ) = σ'}
    for i = 1:length(observable_events)
        event_str = sprintf('(%s,%s)', observable_events{i}, observable_events{i});
        cc.events{end+1} = event_str;
    end
    
    % Σ^{uo,cc} = {(σ, ε) | σ ∈ Σ???}
    for i = 1:length(unobservable_events)
        event_str = sprintf('(%s,epsilon)', unobservable_events{i});
        cc.events{end+1} = event_str;
    end
    
    % 初始状态: X_{0,cc} = ∪_{x0∈X0} {(x0, UR(X0))}
    for x0 = initial_states
        for e0 = Obs_G.initial
            state_str = sprintf('(%d,%s)', x0, mat2str(e0));
            cc.initial{end+1} = state_str;
        end
    end
    
    queue = cc.initial;
    visited = cc.initial;
    
    while ~isempty(queue)
        current_state_str = queue{1};
        queue(1) = [];
        
        cc.states{end+1} = current_state_str;
        
        % 解析当前状态
        tokens = strsplit(current_state_str(2:end-1), ',');
        x1 = str2double(tokens{1});
        e1_str = strjoin(tokens(2:end), ',');
        e1 = eval(e1_str);
        
        % 处理可观事件
        for i = 1:length(observable_events)
            sigma = observable_events{i};
            event_str = sprintf('(%s,%s)', sigma, sigma);
            
            % 检查G中的转移
            next_x1 = [];
            for k = 1:size(transitions, 1)
                % 处理字符矩阵格式的事件（去掉首尾空格）
                current_event = strtrim(transitions(k,2));
                
                % 修复：使用isequal进行字符串比较
                if transitions(k,1) == x1 && isequal(current_event, sigma)
                    next_x1 = [next_x1, transitions(k,3)];
                end
            end
            
            if ~isempty(next_x1)
                % 检查Obs_G中的转移
                key = sprintf('%s_%s', mat2str(sort(e1)), sigma);
                if isKey(Obs_G.delta, key)
                    next_e1 = Obs_G.delta(key);
                    
                    for x_next = unique(next_x1)
                        for e_next = next_e1
                            next_state_str = sprintf('(%d,%s)', x_next, mat2str(e_next));
                            
                            % 记录转移
                            delta_key = sprintf('%s_%s', current_state_str, event_str);
                            if isKey(cc.delta, delta_key)
                                current_next = cc.delta(delta_key);
                                cc.delta(delta_key) = unique([current_next, {next_state_str}]);
                            else
                                cc.delta(delta_key) = {next_state_str};
                            end
                            
                            % 添加到队列
                            if ~ismember(next_state_str, visited)
                                visited{end+1} = next_state_str;
                                queue{end+1} = next_state_str;
                            end
                        end
                    end
                end
            end
        end
        
        % 处理不可观事件
        for i = 1:length(unobservable_events)
            sigma = unobservable_events{i};
            event_str = sprintf('(%s,epsilon)', sigma);
            
            % 检查G中的转移
            next_x1 = [];
            for k = 1:size(transitions, 1)
                % 处理字符矩阵格式的事件（去掉首尾空格）
                current_event = strtrim(transitions(k,2));
                
                % 使用isequal进行字符串比较
                if transitions(k,1) == x1 && isequal(current_event, sigma)
                    next_x1 = [next_x1, transitions(k,3)];
                end
            end
            
            if ~isempty(next_x1)
                for x_next = unique(next_x1)
                    % Obs_G状态不变
                    next_state_str = sprintf('(%d,%s)', x_next, mat2str(e1));
                    
                    delta_key = sprintf('%s_%s', current_state_str, event_str);
                    if isKey(cc.delta, delta_key)
                        current_next = cc.delta(delta_key);
                        cc.delta(delta_key) = unique([current_next, {next_state_str}]);
                    else
                        cc.delta(delta_key) = {next_state_str};
                    end
                    
                    if ~ismember(next_state_str, visited)
                        visited{end+1} = next_state_str;
                        queue{end+1} = next_state_str;
                    end
                end
            end
        end
    end
end