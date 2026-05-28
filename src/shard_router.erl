-module(shard_router).

-export([
         shard_name/1
        ]).
-define(NUM_SHARDS, 4).

shard_name(Topic) ->
    Index =
        erlang:phash2(
          Topic,
          ?NUM_SHARDS
         ),

    list_to_atom("pubsub_shard_" ++
                     integer_to_list(Index)
                ).
