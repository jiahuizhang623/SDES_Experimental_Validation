classdef SystemG < handle
    properties
        states
        initial_states
        alphabet
        observable_events
        unobservable_events
        secret_states
        transitions
        Ql  % 添加Ql属性
    end
    
    methods
        function obj = SystemG()
            % 初始化系统G
            obj.states = [0, 1, 2, 3, 4];
            obj.initial_states = [0];
            obj.alphabet = {'a', 'b', 'c', 'u'};
            obj.observable_events = {'a', 'b', 'c'};
            obj.unobservable_events = {'u'};
            obj.secret_states = [3];
            obj.Ql = {};  % 初始化Ql为空
            
            % 定义转移函数
            obj.transitions = {
                {0, 'a', 2};
                {2, 'a', 4};
                {4, 'a', 4};
                {0, 'u', 1};
                {1, 'a', 3};
                {3, 'a', 4};
                {2, 'c', 1};
                {3, 'b', 2};
            };
        end
        
        function result = delta(obj, state, event)
            % 转移函数
            result = [];
            for i = 1:length(obj.transitions)
                trans = obj.transitions{i};
                if trans{1} == state && strcmp(trans{2}, event)
                    result = [result, trans{3}];
                end
            end
        end
        
        function UR_set = unobservable_reach(obj, state_set)
            % 计算不可观察到达集
            UR_set = state_set;
            changed = true;
            
            while changed
                changed = false;
                new_states = UR_set;
                
                for i = 1:length(UR_set)
                    state = UR_set(i);
                    for j = 1:length(obj.unobservable_events)
                        event = obj.unobservable_events{j};
                        next_states = obj.delta(state, event);
                        for k = 1:length(next_states)
                            if ~ismember(next_states(k), new_states)
                                new_states = [new_states, next_states(k)];
                                changed = true;
                            end
                        end
                    end
                end
                
                UR_set = unique(new_states);
            end
        end
    end
end