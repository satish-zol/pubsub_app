## PubSub delivery fixes

### Issue summary
- Published messages were dropped in `pubsub_shard` because `handle_cast/2` matched `{public, Topic, Message}` instead of `{publish, Topic, Message}`.
- Unsubscribe cleanup used a misspelled ETS API call: `ets:delet_object/2` instead of `ets:delete_object/2`.
- TCP clients could stop processing subsequent commands after receiving a pushed topic message because `{active, once}` was not re-armed in that receive branch.
- Accepted TCP sockets were not transferred to the spawned handler process with `gen_tcp:controlling_process/2`, preventing expected `{tcp, Socket, Data}` delivery to the client handler.

### Code changes
- `src/pubsub_shard.erl`
  - Fixed cast pattern to `{publish, Topic, Message}`.
  - Fixed unsubscribe ETS delete call to `ets:delete_object/2`.
- `src/tcp_client_handler.erl`
  - Added `inet:setopts(Socket, [{active, once}])` after sending `{topic_message, ...}` replies.
- `src/tcp_server.erl`
  - Captured spawned client handler PID and set socket controlling process:
    - `Pid = spawn(...)`
    - `ok = gen_tcp:controlling_process(Socket, Pid)`

### Verification
Rebuild:

`erlc -o ebin src/*.erl`

Integration check (subscriber receives first publish, then unsubscribe suppresses second):

`erl -pa ebin -noshell -eval 'pubsub_sup:start_link(), timer:sleep(200), {ok,Sub}=gen_tcp:connect("localhost",5555,[binary,{packet,line},{active,false}]), {ok,Pub}=gen_tcp:connect("localhost",5555,[binary,{packet,line},{active,false}]), ok=gen_tcp:send(Sub,"SUB demo\n"), timer:sleep(200), ok=gen_tcp:send(Pub,"PUB demo first\n"), {ok,Msg1}=gen_tcp:recv(Sub,0,1500), ok=gen_tcp:send(Sub,"UNSUB demo\n"), timer:sleep(200), ok=gen_tcp:send(Pub,"PUB demo second\n"), R2=gen_tcp:recv(Sub,0,500), io:format("FIRST=~p~nSECOND=~p~n",[Msg1,R2]), case {Msg1,R2} of {<<"[demo] first\n">>,{error,timeout}} -> io:format("TEST_PASS~n"), halt(0); _ -> io:format("TEST_FAIL~n"), halt(1) end.'`
