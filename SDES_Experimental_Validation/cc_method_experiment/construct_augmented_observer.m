function obs_a = construct_augmented_observer(transitions, Obs_G, secret_states, initial_states, unobservable_events, Q_l, Cc_G_Obs)
%% 构造增强观察器 Obs_a(G)
% 输入:
%   transitions - 转移矩阵
%   Obs_G - 标准观察器
%   secret_states - 秘密状态
%   initial_states - 初始状态
%   unobservable_events - 不可观事件列表
%   Q_l - Q^l状态集合
%   Cc_G_Obs - Cc(G, Obs(G))结果
% 输出:
%   obs_a - 增强观察器结构体

    obs_a.states = Obs_G.states;
    obs_a.events = Obs_G.events;
    obs_a.delta = Obs_G.delta;
    
    % 根据公式计算额外的初始状态: X_{0a,obs} = X_{0,obs} ∪ {ê | ?(x,e) ∈ Q^l: ê = e\S}
    extra_initial = {};
    
    for i = 1:length(Q_l)
        state_str = Q_l{i};
        % 解析状态字符串获取e
        tokens = strsplit(state_str(2:end-1), ',');
        e_str = strjoin(tokens(2:end), ',');
        e = eval(e_str);
        
        % 计算 e\S
        e_without_S = setdiff(e, secret_states);
        if ~isempty(e_without_S)
            extra_initial{end+1} = sort(e_without_S);
        end
    end
    
    % 去重
    unique_extra = {};
    for i = 1:length(extra_initial)
        current = extra_initial{i};
        is_duplicate = false;
        for j = 1:length(unique_extra)
            if isequal(current, unique_extra{j})
                is_duplicate = true;
                break;
            end
        end
        if ~is_duplicate
            unique_extra{end+1} = current;
        end
    end
    
    X0_obs = unobservable_reach(transitions, unobservable_events, initial_states);
    obs_a.initial = [{X0_obs}, unique_extra];
    
    fprintf('    Obs_a(G)初始状态: ');
    for i = 1:length(obs_a.initial)
        fprintf('%s ', mat2str(obs_a.initial{i}));
    end
    fprintf('\n');
end