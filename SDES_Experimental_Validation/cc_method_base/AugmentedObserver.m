classdef AugmentedObserver < handle
    properties
        states
        initial_states
        alphabet
        transitions
        G
        Ql
    end
    
    methods
        function obj = AugmentedObserver(G, Ql)  % 构造函数名称必须与类名相同
            obj.G = G;
            obj.alphabet = G.observable_events;
            obj.Ql = Ql;
            obj.build_initial_states();
            obj.states = obj.initial_states;
            obj.transitions = {};
            obj.build_observer();
        end
        
        function build_initial_states(obj)
            % 构建初始状态集
            standard_initial = obj.G.unobservable_reach(obj.G.initial_states);
            obj.initial_states = {standard_initial};
            
            % 添加来自Ql的初始状态 (e\S)
            for i = 1:length(obj.Ql)
                state = obj.Ql{i};
                x = state(1);  % 秘密状态
                e = state(2:end);  % 观察器状态
                e_without_secret = setdiff(e, obj.G.secret_states);
                
                % 总是添加，即使为空集
                if isempty(e_without_secret)
                    new_initial = [];
                else
                    new_initial = sort(e_without_secret);
                end
                
                if ~obj.contains_state(new_initial)
                    obj.initial_states{end+1} = new_initial;
                end
            end
            
            fprintf('   Obs_a(G)初始状态: ');
            for i = 1:length(obj.initial_states)
                if isempty(obj.initial_states{i})
                    fprintf('? ');
                else
                    fprintf('%s ', mat2str(obj.initial_states{i}));
                end
            end
            fprintf('\n');
        end
        
        function result = contains_state(obj, state_set)
            % 检查是否包含某个状态（包括空集）
            for i = 1:length(obj.states)
                if isempty(state_set) && isempty(obj.states{i})
                    result = true;
                    return;
                elseif isequal(sort(obj.states{i}), sort(state_set))
                    result = true;
                    return;
                end
            end
            result = false;
        end
        
        function build_observer(obj)
            % 构建增强观察器
            queue = obj.states;
            visited = containers.Map();
            
            while ~isempty(queue)
                current_state = queue{1};
                queue(1) = [];
                
                if isempty(current_state)
                    key = '[]';
                else
                    key = mat2str(sort(current_state));
                end
                
                if isKey(visited, key)
                    continue;
                end
                visited(key) = true;
                
                % 如果是空集状态，不处理任何转移
                if isempty(current_state)
                    continue;
                end
                
                for i = 1:length(obj.alphabet)
                    event = obj.alphabet{i};
                    next_states = [];
                    
                    % 计算所有可能的下一状态
                    for j = 1:length(current_state)
                        state = current_state(j);
                        states_after_event = obj.G.delta(state, event);
                        next_states = [next_states, states_after_event];
                    end
                    
                    % 只有当存在可达状态时才创建转移
                    if ~isempty(next_states)
                        next_state_set = obj.G.unobservable_reach(unique(next_states));
                        if ~isempty(next_state_set)
                            % 添加转移
                            obj.transitions{end+1} = {current_state, event, next_state_set};
                            
                            % 如果新状态未访问过，加入队列
                            new_key = mat2str(sort(next_state_set));
                            if ~isKey(visited, new_key)
                                queue{end+1} = next_state_set;
                                if ~obj.contains_state(next_state_set)
                                    obj.states{end+1} = next_state_set;
                                end
                            end
                        end
                    end
                    % 注意：如果next_states为空或next_state_set为空，不创建转移
                end
            end
        end
        
        function display(obj)
            % 显示增强观察器信息
            fprintf('Augmented Observer States (%d states):\n', length(obj.states));
            for i = 1:length(obj.states)
                if isempty(obj.states{i})
                    fprintf('  q%d: ?\n', i);
                else
                    fprintf('  q%d: %s\n', i, mat2str(obj.states{i}));
                end
            end
            
            fprintf('\nTransitions (%d transitions):\n', length(obj.transitions));
            for i = 1:length(obj.transitions)
                trans = obj.transitions{i};
                from_state = trans{1};
                event = trans{2};
                to_state = trans{3};
                
                if isempty(from_state)
                    from_str = '?';
                else
                    from_str = mat2str(from_state);
                end
                
                if isempty(to_state)
                    to_str = '?';
                else
                    to_str = mat2str(to_state);
                end
                
                fprintf('  %s --%s--> %s\n', from_str, event, to_str);
            end
        end
    end
end