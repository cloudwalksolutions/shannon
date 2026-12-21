def paginate:
  ($body.cursor // "0" | tonumber) as $from
  | ($from + $pageSize) as $to
  | {data: {
      items: .[$from:$to],
      meta: {nextCursor: (if $to < length then $to | tostring else null end)}
    }};

def signIn:
  if $body.password == .password then {} else error("wrong password") end;

def listSpaces:
  .spaces | paginate;

def listPublishedSpaces:
  [.published[] | {spaceId: .}] | paginate;

def isAsked:
  if $body.pageId
  then .parentPageId == $body.pageId
  else .spaceId == $body.spaceId and .parentPageId == null
  end;

def listPages:
  .pages as $all
  | [ $all[]
      | select(isAsked)
      | . as $page
      | {id, slugId, title, hasChildren: any($all[]; .parentPageId == $page.id)} ]
  | paginate;

def readPage:
  {data: (.pages[] | select(.id == $body.pageId) | {title, content})};

if   $route == "/auth/login"          then signIn
elif $route == "/spaces"              then listSpaces
elif $route == "/public-spaces"       then listPublishedSpaces
elif $route == "/pages/sidebar-pages" then listPages
elif $route == "/pages/info"          then readPage
else error("unexpected \($route)")
end
