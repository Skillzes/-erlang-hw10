-module(code_lock).

-behaviour(gen_statem).

-export([
    start_link/0,
    button/1,
    change_code/1
]).

-export([
    init/1,
    callback_mode/0,
    terminate/3
]).

-export([
    locked/3,
    open/3,
    suspended/3
]).

-record(state, {
    code = "1234",
    entered = [],
    fail_count = 0
}).

start_link() ->
    gen_statem:start_link({local, ?MODULE}, ?MODULE, [], []).

button(Digit) ->
    gen_statem:call(?MODULE, {button, Digit}).

change_code(NewCode) ->
    gen_statem:call(?MODULE, {change_code, NewCode}).

init([]) ->
    {ok, locked, #state{}}.

callback_mode() ->
    state_functions.

terminate(_Reason, _State, _Data) ->
    ok.

locked({call, From}, {button, Digit}, Data) ->
    NewEntered = Data#state.entered ++ [Digit],

    case NewEntered of
        Code when Code =:= Data#state.code ->
            io:format("Correct code. Lock opened.~n"),
            NewData = Data#state{
                entered = [],
                fail_count = 0
            },
            {next_state, open, NewData, [{reply, From, ok}]};

        _ ->
            case length(NewEntered) of
                Len when Len >= length(Data#state.code) ->
                    NewFail = Data#state.fail_count + 1,
                    io:format("Wrong code.~n"),

                    case NewFail >= 3 of
                        true ->
                            io:format("Lock suspended for 10 seconds.~n"),
                            NewData = Data#state{
                                entered = [],
                                fail_count = 0
                            },
                            {next_state, suspended, NewData,
                             [{reply, From, suspended},
                              {state_timeout, 10000, unlock}]};

                        false ->
                            NewData = Data#state{
                                entered = [],
                                fail_count = NewFail
                            },
                            {keep_state, NewData, [{reply, From, error}]}
                    end;

                _ ->
                    NewData = Data#state{
                        entered = NewEntered
                    },
                    {keep_state, NewData, [{reply, From, continue}]}
            end
    end;

locked({call, From}, {change_code, _NewCode}, Data) ->
    {keep_state, Data, [{reply, From, {error, locked}}]}.

open({call, From}, {button, _Digit}, Data) ->
    {keep_state, Data, [{reply, From, already_open}]};

open({call, From}, {change_code, NewCode}, Data) ->
    io:format("Code changed.~n"),
    NewData = Data#state{
        code = NewCode
    },
    {next_state, locked, NewData, [{reply, From, ok}]}.

suspended({call, From}, {button, _Digit}, Data) ->
    {keep_state, Data, [{reply, From, suspended}]};

suspended({call, From}, {change_code, _NewCode}, Data) ->
    {keep_state, Data, [{reply, From, {error, suspended}}]};

suspended(state_timeout, unlock, Data) ->
    io:format("Lock returned to locked state.~n"),
    {next_state, locked, Data}.