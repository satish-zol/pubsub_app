-module(pubsub_shard).

-behaviour(gen_server).

-export([
         start_link/1,
         subscribe/2,
         unsubscribe/2,
         publish/2
        ]).

-export([
         init/1,
         handle_call/3,
         handle_cast/2,
         handle_info/2
        ]).

-record(state, {
                shard_id,
                event_mgr
               }).

%%============================================
%% API
%%============================================

start_link(Id) ->
    Name =
        list_to_atom("pubsub_shard_" ++ integer_to_list(Id)),
    gen_server:start_link(
      {local, Name},
      ?MODULE,
      [Id],
      []
     ).

subscribe(Topic, Pid) ->
    Shard =
        shard_router:shard_name(Topic),
    gen_server:call(Shard, {subscribe, Topic, Pid}).

unsubscribe(Topic, Pid) ->
    Shard =
        shard_router:shard_name(Topic),
    gen_server:call(Shard, {unsubscribe, Topic, Pid}).

publish(Topic, Message) ->
    Shard =
        shard_router:shard_name(Topic),
    gen_server:cast(Shard, {publish, Topic, Message}).

%% ===================================================
%% INIT
%% ===================================================

init([Id]) ->
    case ets:info(pubsub_topics) of
        undefined ->
            ets:new(pubsub_topics,
                    [
                     named_table,
                     public,
                     bag,
                     {read_concurrency, true},
                     {write_concurrency, true}
                    ]
                   );
        _ ->
            ok
    end,

    {ok, EventMgr} = gen_event:start_link(),
    gen_event:add_handler(
      EventMgr,
      pubsub_event_handler,
      []
     ),

    io:format(
      "shard ~p started~n",
      [Id]
     ),

    {ok, #state{shard_id = Id, event_mgr = EventMgr}}.

%%===================================================
%% SUBSCRIBE
%%===================================================

handle_call({subscribe, Topic, Pid}, _From, State) ->
    Ref = erlang:monitor(process, Pid),
    ets:insert(
      pubsub_topics,
      {Topic, Pid, Ref}
     ),

    io:format("~p subscribed to ~p~n", [Pid, Topic]),
    {reply, ok, State};

%%===================================================
%% UNSUBSCRIBE
%%==================================================

handle_call({unsubscribe, Topic, Pid}, _From, State) ->
    Entries = ets:match_object(
               pubsub_topics,
                {Topic, Pid, '_'}
               ),
    lists:foreach(
     fun(E) -> ets:delete_object(pubsub_topics, E)
     end, Entries),
    io:format("~p unsubscribed from ~p~n", [Pid, Topic]),
    {reply, ok, State}.

%%===================================================
%% PUBLISH
%%==================================================

handle_cast({publish, Topic, Message}, State = #state{event_mgr = EventMgr}) ->
    Subscribers = 
        ets:lookup(pubsub_topics, Topic),
    lists:foreach(fun({_, Pid, _}) ->
                          case process_info(Pid, message_queue_len) of
                              {message_queue_len, Len} when Len > 1000 ->
                                  io:format("Slow consumer dropped~n");
                              _ ->
                                  Pid ! {topic_message, Topic, Message}
                          end
                  end,
                  Subscribers
                 ),

        gen_event:notify(EventMgr,
                         {
                          published,
                          Topic,
                          Message,
                          length(Subscribers)
                         }
                        ),
    {noreply, State}.

%%====================================================
%% CLEAN DEAD SUBSCRIBERS
%%===================================================

handle_info({
             'DOWN', Ref, process, Pid, _
            }, State) ->
    Entries = ets:match_object(
               pubsub_topics,
                {'_', Pid, Ref}),
    lists:foreach(
      fun(E) -> ets:delete_object(pubsub_topics,
                                 E)
      end, Entries),
    io:format("Remoed dead subscriber ~p~n", [Pid]),
    {noreply, State};
handle_info(_, State) ->
    {noreply, State}.

