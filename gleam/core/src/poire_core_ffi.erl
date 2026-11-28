-module(poire_core_ffi).
-export([get_env/1]).

%% os:getenv/1 takes and returns a charlist, and returns false when the
%% variable is not set. Gleam's String is a UTF-8 binary and its Result is
%% {ok, _} | {error, _}, so both directions are converted here.
get_env(Name) ->
    case os:getenv(unicode:characters_to_list(Name)) of
        false -> {error, nil};
        Value -> {ok, unicode:characters_to_binary(Value)}
    end.
