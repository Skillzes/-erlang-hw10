-module(code_lock_sup).

-behaviour(supervisor).

-export([start_link/0]).
-export([init/1]).

start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

init([]) ->
    Child =
        #{
            id => code_lock,
            start => {code_lock, start_link, []},
            restart => permanent,
            shutdown => 5000,
            type => worker,
            modules => [code_lock]
        },

    {ok, {{one_for_one, 1, 5}, [Child]}}.