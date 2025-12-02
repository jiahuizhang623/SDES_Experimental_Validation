classdef Observer < handle
    properties
        states
        initial_states
        alphabet
        transitions
        G
    end
    
    methods
        function obj = Observer(G)
            obj.G = G;
            obj.alphabet = G.observable_events;
            % 初始状态直接存储为数组，而不是cell数组
            initial_set = G.unobservable_reach(G.initial_states);
            obj.initial_states = {initial_set};
            obj.states = obj.initial_states;
            obj.transitions = {};
            obj.build_observer();
        end
        
        function build_observer(obj)
            % 构建观察器
            queue = obj.states;  % 直接使用states
            visited = containers.Map();
            
            while ~isempty(queue)
                current_state = queue{1};
                queue(1) = [];
                
                % 直接使用current_state，不需要{1}索引
                key = mat2str(sort(current_state));
                if isKey(visited, key)
                    continue;
                end
                visited(key) = true;
                
                for i = 1:length(obj.alphabet)
                    event = obj.alphabet{i};
                    next_states = [];
                    
                    % 计算所有可能的下一状态
                    for j = 1:length(current_state)
                        state = current_state(j);
                        states_after_event = obj.G.delta(state, event);
                        next_states = [next_states, states_after_event];
                    end
                    
                    if ~isempty(next_states)
                        next_state_set = obj.G.unobservable_reach(unique(next_states));
                        if ~isempty(next_state_set)
                            % 添加转移
                            obj.transitions{end+1} = {current_state, event, next_state_set};
                            
                            % 如果新状态未访问过，加入队列
                            new_key = mat2str(sort(next_state_set));
                            if ~isKey(visited, new_key)
                                new_state_cell = {next_state_set};
                                queue{end+1} = next_state_set;  % 直接存储数组
                                if ~obj.contains_state(next_state_set)
                                    obj.states{end+1} = next_state_set;
                                end
                            end
                        end
                    end
                end
            end
        end
        
        function result = contains_state(obj, state_set)
            % 检查是否包含某个状态
            for i = 1:length(obj.states)
                if isequal(sort(obj.states{i}), sort(state_set))
                    result = true;
                    return;
                end
            end
            result = false;
        end
        
        function display(obj)
            % 显示观察器信息
            fprintf('Observer States (%d states):\n', length(obj.states));
            for i = 1:length(obj.states)
                fprintf('  q%d: %s\n', i, mat2str(obj.states{i}));
            end
            
            fprintf('\nTransitions (%d transitions):\n', length(obj.transitions));
            for i = 1:length(obj.transitions)
                trans = obj.transitions{i};
                fprintf('  %s --%s--> %s\n', ...
                    mat2str(trans{1}), trans{2}, mat2str(trans{3}));
            end
        end
    end
end