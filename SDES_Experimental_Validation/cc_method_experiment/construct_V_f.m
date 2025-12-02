function V_f = construct_V_f(Cc_G_Obs, Cc_G_Obs_a, Q_l, initial_states, secret_states)
%% 构造最终验证器 V_f
% 输入:
%   Cc_G_Obs - Cc(G, Obs(G))结果
%   Cc_G_Obs_a - Cc(G, Obs_a(G))结果
%   Q_l - Q^l状态集合
%   initial_states - 初始状态
%   secret_states - 秘密状态
% 输出:
%   V_f - 最终验证器结构体

    V_f.states = {};
    V_f.initial = Cc_G_Obs.initial;
    V_f.events = union(Cc_G_Obs.events, Cc_G_Obs_a.events);
    V_f.delta = containers.Map();
    
  
    for i = 1:length(Cc_G_Obs.states)
        V_f.states{end+1} = Cc_G_Obs.states{i};
    end
    
    keys_cc = Cc_G_Obs.delta.keys;
    for i = 1:length(keys_cc)
        V_f.delta(keys_cc{i}) = Cc_G_Obs.delta(keys_cc{i});
    end
    
    % 添加Cc(G, Obs_a(G))的状态和转移（除了初始状态）
    for i = 1:length(Cc_G_Obs_a.states)
        if ~ismember(Cc_G_Obs_a.states{i}, V_f.states)
            V_f.states{end+1} = Cc_G_Obs_a.states{i};
        end
    end
    
    keys_cc_a = Cc_G_Obs_a.delta.keys;
    for i = 1:length(keys_cc_a)
        V_f.delta(keys_cc_a{i}) = Cc_G_Obs_a.delta(keys_cc_a{i});
    end
    
    % 连接逻辑：将Q_l状态连接到对应的N_r(x,e)状态
    connection_count = 0;
    for i = 1:length(Q_l)
        ql_state = Q_l{i};
        tokens = strsplit(ql_state(2:end-1), ',');
        x = str2double(tokens{1});
        e_str = strjoin(tokens(2:end), ',');
        e = eval(e_str);
        
        % 计算对应的N_r(x,e)状态
        e_without_S = setdiff(e, secret_states);
        if ~isempty(e_without_S)
            nr_state = sprintf('(%d,%s)', x, mat2str(e_without_S));
            
            % 如果nr_state在Cc_G_Obs_a中存在，则添加连接
            if ismember(nr_state, Cc_G_Obs_a.states)
                % 创建连接转移
                connection_key = sprintf('%s_connect', ql_state);
                V_f.delta(connection_key) = {nr_state};
                connection_count = connection_count + 1;
            end
        end
    end
    
    fprintf('    V_f构造完成 - 总状态数: %d, 连接数: %d\n', length(V_f.states), connection_count);
end