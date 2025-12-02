classdef ConcurrentComposition < handle
    properties
        states
        initial_states
        alphabet
        transitions
        G
        Obs
        name
        is_augmented
        Ql
    end
    
    methods
        function obj = ConcurrentComposition(G, Obs, name, is_augmented, Ql)
            obj.G = G;
            obj.Obs = Obs;
            if nargin > 2
                obj.name = name;
            else
                obj.name = 'ConcurrentComposition';
            end
            if nargin > 3
                obj.is_augmented = is_augmented;
            else
                obj.is_augmented = false;
            end
            if nargin > 4
                obj.Ql = Ql;
            else
                obj.Ql = {};
            end
            obj.build_composition();
        end
        
        function build_composition(obj)
            % 构建并发组合
            obj.states = {};
            obj.transitions = {};
            obj.initial_states = {};
            
            if obj.is_augmented
                % 对于Cc(G, Obs_a(G))，初始状态来自Ql的Nr(x,e) = (x, e\S)
                obj.build_augmented_initial_states();
            else
                % 对于Cc(G, Obs(G))，初始状态为X0 × UR(X0)
                obj.build_standard_initial_states();
            end
            
            queue = obj.initial_states;
            visited = containers.Map();
            
            while ~isempty(queue)
                current_state = queue{1};
                queue(1) = [];
                
                key = mat2str(current_state);
                if isKey(visited, key)
                    continue;
                end
                visited(key) = true;
                
                x = current_state(1);
                e = current_state(2:end);
                
                % 处理可观事件 (σ, σ') ∈ Σ^{o,cc}
                for i = 1:length(obj.G.observable_events)
                    event_G = obj.G.observable_events{i};
                    
                    % 在G中的转移: x' ∈ δ?(x, σ)
                    next_x_states = obj.G.delta(x, event_G);
                    
                    % 在Obs_a(G)中的转移
                    next_e_states = obj.find_next_obs_state(e, event_G);
                    
                    % 如果G中有转移，创建并发组合转移
                    if ~isempty(next_x_states)
                        for k = 1:length(next_x_states)
                            next_state = [next_x_states(k), next_e_states];
                            obj.transitions{end+1} = {current_state, {event_G, event_G}, next_state};
                            
                            if ~obj.contains_state(next_state)
                                obj.states{end+1} = next_state;
                                queue{end+1} = next_state;
                            end
                        end
                    end
                end
                
                % 处理不可观事件 (σ, ε) ∈ Σ^{uo,cc}
                for i = 1:length(obj.G.unobservable_events)
                    event_G = obj.G.unobservable_events{i};
                    next_x_states = obj.G.delta(x, event_G);
                    
                    if ~isempty(next_x_states)
                        for k = 1:length(next_x_states)
                            % 对于不可观事件，Obs_a(G)状态保持不变
                            next_state = [next_x_states(k), e];
                            obj.transitions{end+1} = {current_state, {event_G, 'epsilon'}, next_state};
                            
                            if ~obj.contains_state(next_state)
                                obj.states{end+1} = next_state;
                                queue{end+1} = next_state;
                            end
                        end
                    end
                end
            end
        end
        
        function next_e_states = find_next_obs_state(obj, e, event)
            % 在Obs_a(G)中查找下一状态
            next_e_states = [];
            
            % 如果当前Obs状态是空集，则下一状态也是空集
            if isempty(e)
                next_e_states = [];
                return;
            end
            
            % 在Obs_a(G)的转移中查找
            for j = 1:length(obj.Obs.transitions)
                trans = obj.Obs.transitions{j};
                % 检查转移条件: e --event--> next_e_states
                if isequal(trans{1}, e) && strcmp(trans{2}, event)
                    next_e_states = trans{3};
                    return;
                end
            end
            
            % 如果没有找到转移，则下一状态为空集
            next_e_states = [];
        end
        
        function build_standard_initial_states(obj)
            % 构建标准初始状态：X0 × UR(X0)
            fprintf('   构建Cc(G,Obs(G))初始状态:\n');
            for x0 = obj.G.initial_states
                for i = 1:length(obj.Obs.initial_states)
                    e0 = obj.Obs.initial_states{i};
                    initial_state = [x0, e0];
                    obj.states{end+1} = initial_state;
                    obj.initial_states{end+1} = initial_state;
                    fprintf('      (%d, %s)\n', x0, mat2str(e0));
                end
            end
        end
        
        function build_augmented_initial_states(obj)
            % 构建增强初始状态：来自Ql的Nr(x,e) = (x, e\S)
            fprintf('   构建Cc(G,Obs_a(G))初始状态:\n');
            for i = 1:length(obj.Ql)
                state = obj.Ql{i};
                x = state(1);  % 秘密状态
                e = state(2:end);  % 观察器状态
                e_without_secret = setdiff(e, obj.G.secret_states);
                
                if isempty(e_without_secret)
                    initial_state = [x, []];
                else
                    initial_state = [x, e_without_secret];
                end
                
                obj.states{end+1} = initial_state;
                obj.initial_states{end+1} = initial_state;
                if isempty(e_without_secret)
                    fprintf('      (%d, ?)\n', x);
                else
                    fprintf('      (%d, %s)\n', x, mat2str(e_without_secret));
                end
            end
        end
        
        function result = contains_state(obj, state)
            % 检查是否包含某个状态
            for i = 1:length(obj.states)
                if isequal(obj.states{i}, state)
                    result = true;
                    return;
                end
            end
            result = false;
        end
        
        function display(obj)
            % 显示并发组合信息
            fprintf('%s States (%d states):\n', obj.name, length(obj.states));
            for i = 1:length(obj.states)
                state = obj.states{i};
                if length(state) < 2
                    fprintf('  (%d, [])\n', state(1));
                elseif isempty(state(2:end))
                    fprintf('  (%d, ?)\n', state(1));
                else
                    fprintf('  (%d, %s)\n', state(1), mat2str(state(2:end)));
                end
            end
            
            fprintf('\nTransitions (%d transitions):\n', length(obj.transitions));
            for i = 1:length(obj.transitions)
                trans = obj.transitions{i};
                from_state = trans{1};
                event_pair = trans{2};
                to_state = trans{3};
                
                if length(from_state) < 2 || isempty(from_state(2:end))
                    from_str = sprintf('(%d, ?)', from_state(1));
                else
                    from_str = sprintf('(%d, %s)', from_state(1), mat2str(from_state(2:end)));
                end
                
                if length(to_state) < 2 || isempty(to_state(2:end))
                    to_str = sprintf('(%d, ?)', to_state(1));
                else
                    to_str = sprintf('(%d, %s)', to_state(1), mat2str(to_state(2:end)));
                end
                
                fprintf('  %s --(%s,%s)--> %s\n', ...
                    from_str, event_pair{1}, event_pair{2}, to_str);
            end
        end
    end
end