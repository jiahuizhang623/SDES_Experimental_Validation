function UR_set = unobservable_reach(transitions, unobservable_events, Q)
%% 计算状态集Q的不可观可达集
% 输入:
%   transitions - 转移矩阵 [源状态, 事件(字符矩阵), 目标状态]
%   unobservable_events - 不可观事件列表
%   Q - 初始状态集
% 输出:
%   UR_set - 不可观可达集

    UR_set = Q;
    changed = true;
    
    while changed
        changed = false;
        new_states = [];
        
        for i = 1:length(UR_set)
            q = UR_set(i);
            for j = 1:length(unobservable_events)
                u_event = unobservable_events{j};
                for k = 1:size(transitions, 1)
                    % 处理字符矩阵格式的事件（去掉首尾空格）
                    current_event = strtrim(transitions(k,2));
                    
                    % 使用isequal进行字符串比较
                    if transitions(k,1) == q && isequal(current_event, u_event)
                        next_state = transitions(k,3);
                        if ~ismember(next_state, UR_set)
                            new_states = [new_states, next_state];
                            changed = true;
                        end
                    end
                end
            end
        end
        
        UR_set = unique([UR_set, new_states]);
    end
end