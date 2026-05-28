-module(tcp_client_handler).
-export([start/1, loop/1, handle_command/2]).

start(Socket) ->
    inet:setopts(Socket, [{active, once}]),
    loop(Socket).

loop(Socket) ->
    receive
        {tcp, Socket, Data} ->
            Line = binary_to_list(Data),
            handle_command(
              string:trim(Line),
              Socket
             ),
            inet:setopts(Socket, [{active, once}]),
            loop(Socket);
        {tcp_closed, Socket} ->
            io:format("TCP client disconnected~n");
        {topic_message, Topic, Message} ->
            Reply = 
                io_lib:format("[~s] ~s~n", [Topic, Message]),
            gen_tcp:send(Socket, Reply),
            inet:setopts(Socket, [{active, once}]),
            loop(Socket)
    end.

handle_command(Line, _Socket) ->
    Tokens = string:tokens(Line, " "),
    case Tokens of
        ["SUB", Topic] ->
            pubsub_shard:subscribe(Topic, self());
        ["UNSUB", Topic] ->
            pubsub_shard:unsubscribe(Topic, self());
        ["PUB", Topic | Rest] ->
            Message = string:join(Rest, " "),
            pubsub_shard:publish(Topic, Message);
        _ -> io:format("Unkown Command~n")
    end.

