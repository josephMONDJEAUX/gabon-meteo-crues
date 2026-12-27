-- calendrier de référence pour MetricFlow : une ligne par jour
select cast(range as date) as date_jour
from range(date '1991-01-01', date '2031-01-01', interval 1 day)