-module(pubsub_sup).
-behaviour(supervisor).

-export([start_link/0, init/1]).

-define(NUM_SHARDS, 4).

start_link() ->
    supervisor:start_link(
      {local, ?MODULE},
      ?MODULE,
      []
     ).

init([]) ->
    Shards = lists:map(
                 fun(Id) ->
                         Name = 
                             list_to_atom(
                              "pubsub_shard_" ++ integer_to_list(Id)
                              ),
                         {
                          Name,
                          {
                           pubsub_shard,
                           start_link,
                           [Id]
                          },
                          permanent,
                          5000,
                          worker,
                          [pubsub_shard]
                         }
                 end,
               lists:seq(0, ?NUM_SHARDS - 1)
              ),

    TcpServer =
        {
         tcp_server,
         {
          tcp_server,
          start_link,
          []
         },
         permanent,
         5000,
         worker,
         [tcp_server]
        },
    {
     ok,
     {
      {one_for_one, 5, 10},
      [TcpServer | Shards]
     }
    }.

