select item_id
from {{ ref('fct_ventas') }}
group by item_id
having item_id is null or count(*) <> 1
