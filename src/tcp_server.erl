-module(tcp_server).
-export([start_link/0, accept_loop/1]).

start_link() ->
    {ok, ListenSocket} =
        gen_tcp:listen(
          5555,
          [
           binary,
           {packet, line},
           {active, false},
           {reuseaddr, true}
          ]
         ),
    io:format("TCP Server listening on 5555~n"),
    spawn_link(
      ?MODULE,
      accept_loop,
      [ListenSocket]
     ),

    {ok, self()}.

accept_loop(ListenSocket) ->

    {ok, Socket} =
        gen_tcp:accept(ListenSocket),
    io:format("New TCP client connected~n"),
    Pid =
        spawn(
         tcp_client_handler,
          start,
          [Socket]
         ),
    ok = gen_tcp:controlling_process(Socket, Pid),

    accept_loop(ListenSocket).
