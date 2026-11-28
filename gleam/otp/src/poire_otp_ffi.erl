-module(poire_otp_ffi).
-export([atom_count/0, queue_length/1]).

%% The number of atoms in the VM's atom table, which is never collected.
atom_count() -> erlang:system_info(atom_count).

%% How many messages wait in a process's mailbox; 0 once it has exited, as
%% process_info/2 then returns undefined.
queue_length(Pid) ->
    case erlang:process_info(Pid, message_queue_len) of
        {message_queue_len, Length} -> Length;
        undefined -> 0
    end.
