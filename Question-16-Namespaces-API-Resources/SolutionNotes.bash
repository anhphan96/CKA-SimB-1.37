kubectl api-resources --namespaced -o name > /course/16/resources.txt

for ns in $(kubectl get ns -o name | grep project- | cut -d/ -f2); do
  echo "$ns $(kubectl -n $ns get role --no-headers 2>/dev/null | wc -l)"
done
echo "project-miami with 300 roles" > /course/16/crowded-namespace.txt
