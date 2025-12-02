function observer = construct_observer(transitions, observable_events, unobservable_events, initial_states)
%% 构造系统G的标准观察器
% 输入:
%   transitions - 转移矩阵 [源状态, 事件(字符矩阵), 目标状态]
%   observable_events - 可观事件列表
%   unobservable_events - 不可观事件列表
%   initial_states - 初始状态
% 输出:
%   observer - 观察器结构体

    % 计算初始状态的不可观可达集
    X0_obs = unobservable_reach(transitions, unobservable_events, initial_states);
    
    observer.states = {};
    observer.initial = X0_obs;
    observer.events = observable_events;
    observer.delta = containers.Map();
    
    queue = {X0_obs};
    visited = {};
    visited{end+1} = sort(X0_obs);
    
    while ~isempty(queue)
        current_state = queue{1};
        queue(1) = [];
        
        observer.states{end+1} = current_state;
        
        for i = 1:length(observable_events)
            event = observable_events{i};
            next_states = [];
            
            % 第一步：通过可观事件转移
            for j = 1:length(current_state)
                state = current_state(j);
                for k = 1:size(transitions, 1)
                    % 处理字符矩阵格式的事件（去掉首尾空格）
                    current_event = strtrim(transitions(k,2));
                    
                    % 使用isequal进行字符串比较
                    if transitions(k,1) == state && isequal(current_event, event)
                        next_states = [next_states, transitions(k,3)];
                    end
                end
            end
            
            % 第二步：计算不可观可达集
            if ~isempty(next_states)
                UR_next = unobservable_reach(transitions, unobservable_events, unique(next_states));
                
                if ~isempty(UR_next)
                    key = sprintf('%s_%s', mat2str(sort(current_state)), event);
                    observer.delta(key) = sort(UR_next);
                    
                    % 检查是否为新状态
                    is_new = true;
                    for m = 1:length(visited)
                        if isequal(sort(UR_next), visited{m})
                            is_new = false;
                            break;
                        end
                    end
                    
                    if is_new
                        visited{end+1} = sort(UR_next);
                        queue{end+1} = UR_next;
                    end
                end
            end
        end
    end
end